import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/attachment_downloads.dart';
import '../platform/artifact_download_bridge.dart';
import '../platform/attachment_files.dart';
import '../platform/attachment_http.dart';
import 'download_notices.dart';

enum ArtifactDownloadStatus {
  idle,
  saving,
  cancelling,
  saved,
  cancelled,
  failed,
}

/// One viewer owns one transfer and picker. HTTP clients are private to a
/// transfer: no Raft API headers, cookie jar, or credential persistence.
///
/// With the app's [downloads] (#398) the bytes come through a resumable
/// download that is not the viewer's: closing the viewer does not stop a
/// save, a cut connection continues with Range, and the end of a save the
/// viewer no longer shows is told where [notices] says. Without them (a bare
/// test host) closing the viewer cancels the save.
class ArtifactDownloadController extends ChangeNotifier {
  ArtifactDownloadController({
    required this.origin,
    this.files,
    this.downloads,
    this.notices,
  });
  final Uri origin;
  final AttachmentFiles Function(Dio)? files;
  final AttachmentDownloads? downloads;
  final BuildContext? Function()? notices;
  bool _alive = true;
  CancelToken? _cancel;
  ArtifactDownloadRequest? _request;
  ArtifactDownloadStatus status = ArtifactDownloadStatus.idle;
  RaftTransferProgress progress = RaftTransferProgress.connecting;
  String filename = '';
  bool unsupportedOrigin = false;
  bool get busy => _cancel != null;
  bool get retryable => !busy && _request != null;

  bool sameOrigin(Uri uri) =>
      const {'http', 'https'}.contains(uri.scheme) &&
      uri.userInfo.isEmpty &&
      uri.scheme == origin.scheme &&
      uri.host.toLowerCase() == origin.host.toLowerCase() &&
      uri.port == origin.port;

  void receive(ArtifactDownloadRequest request) {
    if (!_alive || busy) return;
    final uri = Uri.tryParse(request.url);
    if (request.rejected || uri == null || !sameOrigin(uri)) {
      _request = null;
      filename = '';
      unsupportedOrigin = true;
      status = ArtifactDownloadStatus.failed;
      notifyListeners();
      return;
    }
    _request = request;
    unawaited(_save(request));
  }

  Future<void> retry() async {
    final request = _request;
    if (_alive && !busy && request != null) await _save(request);
  }

  void cancel() {
    if (!_alive) return;
    _cancel?.cancel();
    status = busy
        ? ArtifactDownloadStatus.cancelling
        : ArtifactDownloadStatus.cancelled;
    notifyListeners();
  }

  void dismiss() {
    if (!_alive || busy) return;
    _request = null;
    status = ArtifactDownloadStatus.idle;
    notifyListeners();
  }

  /// The app's downloads key an artifact link's save by its origin.
  (String, String) get _scope => ('artifact-link', origin.origin);

  Future<void> _save(ArtifactDownloadRequest request) async {
    final downloads = this.downloads;
    // Another viewer is saving this file: its progress toast shows it.
    final release = downloads?.reserve(_scope, request.url);
    if (downloads != null && release == null) return;
    final cancel = CancelToken();
    _cancel = cancel;
    // The viewer's save; with the app's downloads, the person's until they
    // cancel it, wherever they went.
    bool current() => (_alive || downloads != null) && !cancel.isCancelled;
    filename = AttachmentFiles.safeFilename(request.filename);
    status = ArtifactDownloadStatus.saving;
    unsupportedOrigin = false;
    progress = RaftTransferProgress.connecting;
    notifyListeners();
    final dio = AttachmentHttp.create();
    // Follow redirects ourselves: the platform HTTP adapter must never take a
    // cookie to a Location on another origin (including another port).
    dio.options.followRedirects = false;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (!current() || !sameOrigin(options.uri)) {
            handler.reject(DioException(requestOptions: options));
            return;
          }
          if (request.cookie.isNotEmpty) {
            options.headers['Cookie'] = request.cookie;
          }
          if (request.userAgent.isNotEmpty) {
            options.headers['User-Agent'] = request.userAgent;
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          // ignore: raft_lints/avoid_caught_exception_text -- Only typed response status and Location control same-origin redirects; no exception text is shown or logged.
          final response = error.response;
          final location = response?.headers.value('location');
          final hops =
              error.requestOptions.extra['artifactRedirects'] as int? ?? 0;
          if (current() &&
              const {301, 302, 303, 307, 308}.contains(response?.statusCode) &&
              location != null &&
              hops < 4) {
            final relative = Uri.tryParse(location);
            final target = relative == null
                ? null
                : error.requestOptions.uri.resolveUri(relative);
            if (target != null && sameOrigin(target)) {
              final next = error.requestOptions.copyWith(
                path: target.toString(),
                extra: {
                  ...error.requestOptions.extra,
                  'artifactRedirects': hops + 1,
                },
              );
              try {
                handler.resolve(await dio.fetch<dynamic>(next));
                return;
              } on DioException catch (failure) {
                handler.next(failure);
                return;
              }
            }
            unsupportedOrigin = true;
          }
          handler.next(error);
        },
      ),
    );
    try {
      final saver =
          files?.call(dio) ??
          AttachmentFiles(dio: dio, discardIncompleteDestination: true);
      void report(int received, int total) {
        if (!_alive || cancel.isCancelled) return;
        progress = RaftTransferProgress(received: received, total: total);
        notifyListeners();
      }

      final saved = await saver.save(
        url: request.url,
        filename: filename,
        mimeType: request.mimeType,
        cancel: cancel,
        authorized: current,
        onProgress: report,
        transfer: downloads == null
            ? null
            : (temporary) => _transfer(
                downloads,
                dio,
                saver,
                request,
                cancel,
                temporary,
                report,
                release!,
              ),
      );
      if (!_alive) {
        _announce(saved == null ? null : true);
        return;
      }
      status = saved == null
          ? ArtifactDownloadStatus.cancelled
          : ArtifactDownloadStatus.saved;
      if (saved != null) _request = null;
    } catch (error) {
      final stopped =
          (error is DioException && CancelToken.isCancel(error)) ||
          error is AttachmentDownloadCancelled;
      if (_alive) {
        status = stopped
            ? ArtifactDownloadStatus.cancelled
            : ArtifactDownloadStatus.failed;
      } else if (!stopped) {
        _announce(false);
      }
    } finally {
      release?.call();
      dio.close(force: true);
      _cancel = null;
      if (_alive) notifyListeners();
    }
  }

  /// One request of the resumable download, through the transfer's own
  /// client (its cookie, its same-origin redirects).
  Future<void> _transfer(
    AttachmentDownloads downloads,
    Dio dio,
    AttachmentFiles saver,
    ArtifactDownloadRequest request,
    CancelToken cancel,
    File temporary,
    void Function(int, int) report,
    VoidCallback release,
  ) async {
    final partial = await saver.resumableStaging('$_scope|${request.url}');
    if (cancel.isCancelled) throw const AttachmentDownloadCancelled();
    final job = downloads.stage(
      scope: _scope,
      id: request.url,
      partial: partial,
      open: (headers, token, {required refresh}) async =>
          (await dio.get<ResponseBody>(
            request.url,
            cancelToken: token,
            options: Options(
              responseType: ResponseType.stream,
              receiveTimeout: const Duration(seconds: 45),
              headers: headers,
              validateStatus: (status) =>
                  status == 200 || status == 206 || status == 416,
            ),
          )).data!,
    );
    // The running download guards it from here on.
    release();
    unawaited(cancel.whenCancel.then((_) => job.cancel()));
    void progressed() {
      final now = job.progress.value;
      if (now != null) report(now.received, now.total ?? -1);
    }

    job.progress.addListener(progressed);
    final toast = notices == null
        ? null
        : showDownloadProgress(notices!, job, filename: filename);
    try {
      await job.done;
    } finally {
      job.progress.removeListener(progressed);
      toast?.dismiss();
    }
    try {
      await partial.rename(temporary.path);
    } on FileSystemException {
      await partial.copy(temporary.path);
      await partial.delete();
    }
  }

  /// The end of a save the closed viewer no longer shows: `Saved {name}`,
  /// or that it failed. Nothing for a declined or cancelled one.
  void _announce(bool? saved) {
    final c = notices?.call();
    if (saved == null || c == null || !c.mounted) return;
    showRaftToast(
      c,
      saved
          ? raftFormat(c, 'Saved {name}', {'name': filename})
          : raftText(c, 'Download failed. Try again.'),
      tone: saved ? RaftToastRecipeTone.success : RaftToastRecipeTone.error,
    );
  }

  @override
  void dispose() {
    retire();
    super.dispose();
  }

  /// The viewer closed. Without the app's downloads its save stops here.
  void retire() {
    _alive = false;
    _request = null;
    if (downloads == null) _cancel?.cancel();
  }
}
