import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart' show RaftApiException;

import '../platform/attachment_files.dart';
import '../platform/attachment_http.dart';
import 'attachment_image_repository.dart';

/// The download ended because it was cancelled (by the user, or because the
/// account or server it belongs to is no longer the workspace's).
class AttachmentDownloadCancelled implements Exception {
  const AttachmentDownloadCancelled();
}

/// Waits between attempts after the network failed with no new byte. A byte
/// received starts the sequence again.
const attachmentDownloadRetryDelays = [
  Duration(seconds: 1),
  Duration(seconds: 2),
  Duration(seconds: 4),
  Duration(seconds: 8),
  Duration(seconds: 15),
  Duration(seconds: 15),
  Duration(seconds: 15),
  Duration(seconds: 15),
];

/// One attachment's original on its way into the attachment cache. It belongs
/// to [AttachmentDownloads], not to a page: a surface listens to [progress]
/// and [done] and stops listening when it goes, which does not stop the
/// transfer. Only [cancel] or the end of its account and server scope do.
class AttachmentDownload {
  AttachmentDownload._();
  final _token = CancelToken();
  final _done = Completer<void>();

  /// Bytes so far, throttled; the received count includes resumed bytes.
  final progress = AttachmentTransfer();

  /// Completes when the cache holds the file; fails with
  /// [AttachmentDownloadCancelled] or the transfer's last error.
  Future<void> get done => _done.future;

  void cancel() {
    if (!_token.isCancelled) _token.cancel('cancelled');
  }
}

/// The app-level owner of attachment downloads, one per workspace
/// (`AttachmentMedia`), so a transfer outlives every page that shows it.
///
/// A download is keyed by the account and server scope it started under and
/// the attachment id: asking again joins it. It writes only into that scope's
/// folder of the attachment cache, through [AttachmentDiskCache.fetchFile]
/// (one writer per entry). The bytes so far stay in the cache's partial file,
/// so a cut connection, a cancelled page or an app restart continues from
/// the last byte with a Range request where the server allows it.
class AttachmentDownloads extends ChangeNotifier {
  AttachmentDownloads({
    this.dio,
    this.retryDelays = attachmentDownloadRetryDelays,
  });

  /// The storage client for signed addresses ([signedAttachmentOpen]); the
  /// shared attachment client when null.
  final Dio? dio;
  final List<Duration> retryDelays;
  final _running = <(Object, String), AttachmentDownload>{};
  final _reserved = <(Object, String), Object>{};
  bool _disposed = false;

  /// The running download of [attachmentId] under [scope], if any. A
  /// cancelled one still winding down is not running: asking again starts a
  /// new one.
  AttachmentDownload? of(Object scope, String attachmentId) {
    final running = _running[(scope, attachmentId)];
    return running == null || running._token.isCancelled ? null : running;
  }

  /// Keeps a second save of [attachmentId] under [scope] from starting while
  /// the person picks where the first one goes: both would wait on one
  /// [stage] and move its one partial. Null while a save of it is being
  /// picked or is running; otherwise call the returned function once the
  /// save has staged its download, or has ended.
  VoidCallback? reserve(Object scope, String attachmentId) {
    final key = (scope, attachmentId);
    if (of(scope, attachmentId) != null || _reserved.containsKey(key)) {
      return null;
    }
    final mark = Object();
    _reserved[key] = mark;
    return () {
      if (identical(_reserved[key], mark)) _reserved.remove(key);
    };
  }

  /// Starts a download with no cache entry behind it (a save to a place the
  /// person picked): the bytes collect in [partial], a private file that
  /// stays when it stops so a later request resumes from it. When [done]
  /// completes, [partial] holds the whole file and is the caller's to move.
  /// Asking again while it runs joins it.
  AttachmentDownload stage({
    required Object scope,
    required String id,
    required File partial,
    required AttachmentDownloadOpen open,
  }) => _start((scope, id), (download) async {
    await _sweep(partial.parent);
    if (!_disposed) notifyListeners();
    await resumeAttachmentDownload(
      open: open,
      partial: partial,
      cancel: download._token,
      onProgress: download.progress.report,
      retryDelays: retryDelays,
    );
  });

  /// Partials nobody resumed for [AttachmentDiskCache.resumeMaxAge] go.
  static Future<void> _sweep(Directory folder) async {
    final cutoff = DateTime.now().subtract(AttachmentDiskCache.resumeMaxAge);
    try {
      await for (final entry in folder.list()) {
        if (entry is File && (await entry.lastModified()).isBefore(cutoff)) {
          await entry.delete();
        }
      }
    } on FileSystemException {
      // Not there yet, or another sweep took it.
    }
  }

  /// Starts the download, or joins the one already running.
  AttachmentDownload fetch({
    required AttachmentImageScope scope,
    required String attachmentId,
    required AttachmentDiskCache cache,
    required AttachmentImageStoreKey key,
    required String filename,
    int? expectedBytes,
    required AttachmentDownloadOpen open,
    bool resigns = false,
  }) => _start((scope, attachmentId), (download) async {
    final partial = await cache.partialFile(key, filename: filename);
    if (partial == null) throw const AttachmentCacheUnavailable();
    // Callers may be building (a preview's first load): listeners hear of
    // the new download after this await, never inside the caller's frame.
    if (!_disposed) notifyListeners();
    final held = await cache.fetchFile(
      key,
      filename: filename,
      expectedBytes: expectedBytes,
      cancel: download._token,
      onProgress: download.progress.report,
      download: (destination, shared, report) async {
        await resumeAttachmentDownload(
          open: open,
          partial: partial,
          cancel: shared,
          onProgress: report,
          retryDelays: retryDelays,
          resigns: resigns,
        );
        await partial.rename(destination.path);
      },
    );
    if (held == null) throw const AttachmentDownloadCancelled();
    held.release();
  });

  AttachmentDownload _start(
    (Object, String) id,
    Future<void> Function(AttachmentDownload download) run,
  ) {
    final running = _running[id];
    if (running != null && !running._token.isCancelled) return running;
    final download = AttachmentDownload._();
    // Nobody may be waiting when it fails (every page left).
    unawaited(download.done.then<void>((_) {}, onError: (Object _) {}));
    if (_disposed) {
      download.progress.dispose();
      download._done.completeError(const AttachmentDownloadCancelled());
      return download;
    }
    _running[id] = download;
    unawaited(() async {
      try {
        // A cancelled one still closing its file: the bytes it holds are
        // where this one continues from.
        await running?.done.then<void>((_) {}, onError: (Object _) {});
        await run(download);
        download.progress.flush();
        download._done.complete();
      } catch (error, trace) {
        download._done.completeError(
          download._token.isCancelled
              ? const AttachmentDownloadCancelled()
              : error,
          trace,
        );
      } finally {
        if (identical(_running[id], download)) _running.remove(id);
        if (!_disposed) notifyListeners();
        // Its listeners (cards, toasts) drop it on this notification.
        download.progress.dispose();
      }
    }());
    return download;
  }

  /// The workspace's scope is now [scope]: downloads of any other account,
  /// server or session generation stop at once and write nothing more. Their
  /// bytes so far stay in their own scope's folder (a purge removes them).
  void synchronize(Object scope) {
    for (final entry in _running.entries.toList()) {
      if (entry.key.$1 != scope) entry.value.cancel();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    for (final download in _running.values.toList()) {
      download.cancel();
    }
    super.dispose();
  }
}

/// What a partial download was validated by, kept beside it.
typedef _Validators = ({int? total, String? validator});

Future<_Validators?> _readValidators(File file) async {
  try {
    final value = jsonDecode(await file.readAsString());
    if (value is! Map) return null;
    final total = value['total'];
    final validator = value['validator'];
    return (
      total: total is int && total > 0 ? total : null,
      validator: validator is String && validator.isNotEmpty ? validator : null,
    );
  } catch (_) {
    return null;
  }
}

final _contentRangePattern = RegExp(r'^bytes\s+(\d+)-(\d+)/(\d+|\*)$');

/// `bytes 100-199/1000` → (100, 199, 1000); null for a range that is not
/// inside its total, and for `/*` (an unknown total cannot say the file is
/// whole).
({int start, int end, int total})? _contentRange(String? value) {
  final match = _contentRangePattern.firstMatch(value?.trim() ?? '');
  if (match == null || match[3] == '*') return null;
  final start = int.parse(match[1]!);
  final end = int.parse(match[2]!);
  final total = int.parse(match[3]!);
  if (start > end || end >= total) return null;
  return (start: start, end: end, total: total);
}

/// Signing again this many times in a row with no byte received means the
/// refusal is not a lapsed signature.
const _resignLimit = 2;

/// The connection ended before the declared length arrived.
class _Truncated implements Exception {
  const _Truncated();
}

/// Opens one request of a download with [headers] added (Range, If-Range)
/// and answers its status, headers and body; 200, 206 and 416 are answers,
/// anything else throws. [refresh] asks for a fresh signed address: the
/// request before failed.
typedef AttachmentDownloadOpen = Future<ResponseBody> Function(
  Map<String, String> headers,
  CancelToken cancel, {
  required bool refresh,
});

/// [AttachmentDownloadOpen] for a signed storage address from [url], read
/// with [dio] (the shared attachment client by default: no Raft session).
AttachmentDownloadOpen signedAttachmentOpen(
  Future<String> Function({required bool refresh}) url, {
  Dio? dio,
}) => (headers, cancel, {required refresh}) async {
  final address = await url(refresh: refresh);
  if (cancel.isCancelled) throw const AttachmentDownloadCancelled();
  final response = await (dio ?? AttachmentHttp.shared).get<ResponseBody>(
    AttachmentFiles.attachmentUri(address).toString(),
    cancelToken: cancel,
    options: Options(
      responseType: ResponseType.stream,
      // Storage answers at once; a connection that sends nothing this long
      // is dead (a network that dropped and came back), so the retry
      // resumes from the last byte instead of waiting on it.
      receiveTimeout: const Duration(seconds: 20),
      headers: headers,
      validateStatus: (status) =>
          status == 200 || status == 206 || status == 416,
    ),
  );
  return response.data!;
};

/// Downloads into [partial], continuing from its length when a validator file
/// beside it says which response those bytes came from: `Range: bytes=N-`
/// (and `If-Range` with the strong ETag or Last-Modified when the server sent
/// one). Only a 206 whose `Content-Range` starts at N with the same total
/// continues; a 200 or anything else starts over at byte 0, and a 416
/// discards the bytes. A network failure is retried after [retryDelays] with a
/// fresh signed URL ([url] with `refresh`), from the last byte written; a byte
/// received resets the delays. A redirect the client did not follow and
/// client errors fail at once. Storage refusing the request (401/403) means a
/// lapsed signature only when [open] signs its address again ([resigns]);
/// then it signs again at most [_resignLimit] times without a byte between.
/// [cancel] stops it between chunks; the partial stays.
Future<void> resumeAttachmentDownload({
  required AttachmentDownloadOpen open,
  required File partial,
  required CancelToken cancel,
  required void Function(int received, int total) onProgress,
  List<Duration> retryDelays = attachmentDownloadRetryDelays,
  bool resigns = false,
}) async {
  final validators = File('${partial.path}.json');
  var refresh = false;
  var attempt = 0;
  var resigned = 0;
  Future<void> restart() async {
    if (await partial.exists()) await partial.delete();
    if (await validators.exists()) await validators.delete();
  }

  while (true) {
    if (cancel.isCancelled) throw const AttachmentDownloadCancelled();
    final known = await _readValidators(validators);
    var offset = known != null && await partial.exists()
        ? await partial.length()
        : 0;
    if (known?.total != null && offset > known!.total!) offset = 0;
    if (offset > 0 && offset == known?.total) {
      // An earlier run wrote the last byte and stopped before it finished:
      // there is nothing left to ask for.
      onProgress(offset, offset);
      await validators.delete();
      return;
    }
    try {
      final response = await open(
        {
          if (offset > 0) 'range': 'bytes=$offset-',
          if (offset > 0 && known?.validator != null)
            'if-range': known!.validator!,
        },
        cancel,
        refresh: refresh,
      );
      if (cancel.isCancelled) {
        unawaited(response.stream.listen(null).cancel());
        throw const AttachmentDownloadCancelled();
      }
      final headers = {
        for (final entry in response.headers.entries)
          entry.key.toLowerCase(): entry.value.firstOrNull,
      };
      String? header(String name) => headers[name];
      final body = response.stream;
      final status = response.statusCode;
      final range = _contentRange(header('content-range'));
      final continues =
          status == 206 &&
          offset > 0 &&
          range != null &&
          range.start == offset &&
          (known?.total == null || range.total == known!.total);
      if (status == 416 || (status == 206 && !continues)) {
        // Not a continuation of the bytes held: drop them and ask again.
        unawaited(body.listen(null).cancel());
        await restart();
        if (attempt >= retryDelays.length) {
          throw const FileSystemException('The download could not resume.');
        }
        attempt++;
        continue;
      }
      final start = continues ? offset : 0;
      final total = continues
          ? range.total
          : int.tryParse(header('content-length') ?? '');
      final etag = header('etag');
      final validator = etag != null && !etag.startsWith('W/')
          ? etag
          : header('last-modified');
      await validators.writeAsString(
        jsonEncode({'total': total, 'validator': validator}),
        flush: true,
      );
      final sink = await partial.open(
        mode: start == 0 ? FileMode.write : FileMode.append,
      );
      var received = start;
      var writing = Future<void>.value();
      try {
        onProgress(received, total ?? -1);
        // Cancel ends the read at once, also while the connection is stalled
        // (dio leaves a stream response open when its token is cancelled).
        final read = Completer<void>();
        void fail(Object error, [StackTrace? trace]) {
          if (!read.isCompleted) read.completeError(error, trace);
        }

        late final StreamSubscription<Uint8List> chunks;
        chunks = body.listen(
          (chunk) {
            chunks.pause();
            writing = sink.writeFrom(chunk).then((_) {
              received += chunk.length;
              attempt = 0;
              resigned = 0;
              onProgress(received, total ?? -1);
              chunks.resume();
            }, onError: fail);
          },
          onError: fail,
          onDone: () {
            if (!read.isCompleted) read.complete();
          },
          cancelOnError: true,
        );
        unawaited(
          cancel.whenCancel.then((_) {
            unawaited(chunks.cancel());
            fail(const AttachmentDownloadCancelled());
          }),
        );
        try {
          await read.future;
        } finally {
          await chunks.cancel();
        }
      } finally {
        await writing.then<void>((_) {}, onError: (Object _) {});
        await sink.close();
      }
      if (cancel.isCancelled) throw const AttachmentDownloadCancelled();
      if (continues && received - start > range.end - range.start + 1) {
        // More than the range it named: the bytes are not that range.
        await restart();
        throw const _Truncated();
      }
      if (total != null && received != total) throw const _Truncated();
      await validators.delete();
      return;
    } on AttachmentDownloadCancelled {
      rethrow;
    } on FileSystemException {
      rethrow;
    } catch (error) {
      if (cancel.isCancelled ||
          (error is RaftApiException && error.staleScope)) {
        throw const AttachmentDownloadCancelled();
      }
      final status = switch (error) {
        DioException(:final response) => response?.statusCode,
        RaftApiException(:final status) => status,
        _ => null,
      };
      // A client that throws for 416 (the Raft API client): the held bytes
      // are past the end, as above.
      if (status == 416) {
        await restart();
        if (attempt >= retryDelays.length) rethrow;
        attempt++;
        continue;
      }
      // Storage refusing a signed address means the signature lapsed; the
      // API refusing to sign, or a fixed address refused, is an answer.
      final expired =
          resigns &&
          resigned < _resignLimit &&
          error is DioException &&
          (status == 401 || status == 403);
      if (expired) resigned++;
      if (status != null &&
          status >= 300 &&
          status < 500 &&
          !expired &&
          status != 408 &&
          status != 429) {
        rethrow;
      }
      if (attempt >= retryDelays.length) rethrow;
      final delay = retryDelays[attempt++];
      await Future.any([Future<void>.delayed(delay), cancel.whenCancel]);
      // The signed URL lives five minutes: sign again after any failure.
      refresh = true;
    }
  }
}
