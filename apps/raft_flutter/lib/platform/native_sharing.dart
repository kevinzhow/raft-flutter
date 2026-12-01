import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:receive_intent/receive_intent.dart' as intents;
import 'package:uri_content/uri_content.dart';

import 'attachment_files.dart';
import 'attachment_http.dart';
import 'cache_staging.dart';
import 'incoming_share_inbox.dart';

Uri? _parseContentUri(Object? raw) {
  if (raw is! String) return null;
  final uri = Uri.tryParse(raw);
  return uri != null && uri.scheme == 'content' && uri.host.isNotEmpty
      ? uri
      : null;
}

class IncomingSharedFile {
  const IncomingSharedFile(
    this.uri,
    this.filename,
    this.mimeType,
    this.sizeBytes,
  );
  final String uri, filename, mimeType;
  final int? sizeBytes;
}

class IncomingShare {
  const IncomingShare({this.text, this.files = const [], this.token});
  final String? token;
  final String? text;
  final List<IncomingSharedFile> files;
  static IncomingShare? parse(dynamic value) {
    if (value is! Map) return null;
    final files = <IncomingSharedFile>[];
    for (final entry
        in (value['files'] is List ? value['files'] as List : const [])) {
      if (entry is! Map ||
          entry['filename'] is! String ||
          _parseContentUri(entry['uri']) == null) {
        return null;
      }
      files.add(
        IncomingSharedFile(
          entry['uri'],
          AttachmentFiles.safeFilename(entry['filename']),
          entry['mimeType'] is String
              ? entry['mimeType']
              : 'application/octet-stream',
          entry['sizeBytes'] is num
              ? (entry['sizeBytes'] as num).toInt()
              : null,
        ),
      );
    }
    if (files.length > 10) return null;
    final text = value['text'] is String ? value['text'] as String : null;
    if (text != null && text.length > 65536 ||
        files.isEmpty && (text == null || text.isEmpty)) {
      return null;
    }
    return IncomingShare(text: text, files: files);
  }
}

class SharedFileLease {
  SharedFileLease(
    this.file, {
    Duration lifetime = const Duration(minutes: 15),
    bool staged = true,
  }) {
    _timer = Timer(lifetime, () => unawaited(dispose()));
    if (staged) _release = holdStaging(file.parent.path);
  }
  final File file;
  void Function()? _release;
  Timer? _timer;
  Future<void>? _disposal;

  void cancelExpiry() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> dispose() => _disposal ??= _dispose();
  Future<void> _dispose() async {
    _timer?.cancel();
    _timer = null;
    _release?.call();
    _release = null;
    if (await file.parent.exists()) await file.parent.delete(recursive: true);
  }
}

class NativeSharing {
  NativeSharing({
    MethodChannel? channel,
    Dio? dio,
    Future<Directory> Function()? temporaryDirectory,
    Future<Directory> Function()? stagingDirectory,
    bool? supported,
    bool? ios,
    Stream<Uint8List> Function(Uri)? readContent,
    Future<Directory> Function()? incomingDirectory,
  }) : channel = channel ?? const MethodChannel('app.raft/sharing'),
       _dio = dio ?? AttachmentHttp.shared,
       _readContent =
           readContent ??
           ((uri) =>
               UriContent().getContentStream(uri, bufferSize: 256 * 1024)),
       _temporaryDirectory = temporaryDirectory ?? getTemporaryDirectory,
       _stagingDirectory = stagingDirectory ?? cacheStagingDirectory,
       _ios = ios ?? Platform.isIOS,
       supported = supported ?? (Platform.isAndroid || Platform.isIOS) {
    final androidNativeCopy =
        readContent == null && Platform.isAndroid && this.supported;
    inbox = IncomingShareInbox(
      incomingDirectory ?? _incomingDirectory,
      _readContent,
      copyContent: androidNativeCopy
          ? (uri, file, limit, onBytes) async {
              final id = ++_copyIds;
              _copyProgress[id] = onBytes;
              try {
                return (await this.channel.invokeMethod<int>('copyIncoming', {
                      'uri': uri.toString(),
                      'path': file.path,
                      'limit': limit,
                      'id': id,
                    })) ??
                    (throw const FormatException('Shared file unavailable'));
              } finally {
                _copyProgress.remove(id);
              }
            }
          : null,
    );
    if (androidNativeCopy) {
      this.channel.setMethodCallHandler((call) async {
        if (call.method != 'copyProgress') {
          throw MissingPluginException(call.method);
        }
        final args = call.arguments;
        if (args is Map && args['id'] is int && args['bytes'] is int) {
          _copyProgress[args['id'] as int]?.call(args['bytes'] as int);
        }
        return null;
      });
    }
  }
  int _copyIds = 0;
  final _copyProgress = <int, void Function(int)>{};
  late final IncomingShareInbox inbox;
  Future<Directory> _incomingDirectory() async {
    if (supported) {
      final path = await channel.invokeMethod<String>('incomingDirectory');
      if (path != null) return Directory(path);
    }
    return Directory(
      p.join((await _temporaryDirectory()).path, 'raft-incoming'),
    );
  }

  final MethodChannel channel;
  final Dio _dio;

  final Future<Directory> Function() _temporaryDirectory;

  final Future<Directory> Function() _stagingDirectory;
  final bool supported;
  final bool _ios;
  final _deliveredInboxTokens = <String>{};
  final Stream<Uint8List> Function(Uri) _readContent;
  final _readers = <StreamIterator<Uint8List>>{};
  StreamSubscription<intents.Intent?>? _intentSubscription;
  Future<void> _incomingWork = Future.value();
  Future<void>? _initialization;
  static const maxIncomingBytes = 50 * 1024 * 1024;
  void Function(IncomingShare)? _receiver;
  final _pending = Queue<IncomingShare>();
  set onIncoming(void Function(IncomingShare)? receiver) {
    _receiver = receiver;
    while (receiver != null &&
        identical(_receiver, receiver) &&
        _pending.isNotEmpty &&
        !_closed) {
      receiver(_pending.removeFirst());
    }
  }

  void receive(IncomingShare incoming) {
    if (_closed) return;
    if (_receiver == null) {
      _pending.addLast(incoming);
    } else {
      _receiver!(incoming);
    }
  }

  void Function() registerReceiver(void Function(IncomingShare) receiver) {
    onIncoming = receiver;
    return () {
      if (identical(_receiver, receiver)) _receiver = null;
    };
  }

  bool _closed = false;

  Future<void> init() => _initialization ??= _init();

  static bool isIncomingShareLink(Uri uri) =>
      uri.scheme == 'raft' &&
      uri.host == 'share' &&
      uri.userInfo.isEmpty &&
      !uri.hasPort &&
      !uri.hasQuery &&
      !uri.hasFragment &&
      RegExp(r'^/[a-f0-9]{32}$').hasMatch(uri.path);

  Future<T?> _tryPlugin<T>(Future<T?> Function() action) async {
    try {
      return await action();
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<void> _init() async {
    if (!supported || _closed) return;
    if (_ios) {
      await _recoverInbox();
      return;
    }
    _intentSubscription = intents.ReceiveIntent.receivedIntentStream.listen(
      (intent) => unawaited(_queueIntent(intent)),
      onError: (Object _) {},
    );
    final launching = _tryPlugin(
      () async => _queueIntent(await intents.ReceiveIntent.getInitialIntent()),
    );
    await Future.wait([launching, _recoverInbox(after: launching)]);
    if (!_closed) {
      await _tryPlugin(() => channel.invokeMethod<void>('sharingReady'));
    }
  }

  Future<void> _recoverInbox({Future<void>? after}) async {
    try {
      final pending = await inbox.pending();
      if (after != null) await after;
      for (final share in pending) {
        if (_closed) return;
        if (share.token != null && !_deliveredInboxTokens.add(share.token!)) {
          continue;
        }
        if (_deliveredInboxTokens.length > 256) {
          _deliveredInboxTokens.remove(_deliveredInboxTokens.first);
        }
        receive(share);
      }
    } catch (_) {}
  }

  Future<void> resume() async {
    if (!_ios || !supported || _closed) return;
    await init();
    if (_closed) return;
    _incomingWork = _incomingWork.then((_) => _recoverInbox());
    await _incomingWork;
  }

  Future<void> _queueIntent(intents.Intent? intent) {
    return _incomingWork = _incomingWork.then((_) async {
      if (_closed ||
          intent == null ||
          !const [
            'android.intent.action.SEND',
            'android.intent.action.SEND_MULTIPLE',
          ].contains(intent.action)) {
        return;
      }
      final extras = intent.extra ?? const <String, dynamic>{};
      final raw =
          extras['app.raft.sharedUris'] ??
          extras['android.intent.extra.STREAM'];
      final uris = (raw is List ? raw : [?raw]);
      final text = extras['android.intent.extra.TEXT'];
      if (uris.length > 10 ||
          uris.any((raw) => _parseContentUri(raw) == null) ||
          (text != null && (text is! String || text.length > 65536))) {
        return;
      }
      var files = <dynamic>[
        for (final uri in uris) {'uri': uri, 'filename': 'attachment'},
      ];
      if (uris.isNotEmpty) {
        files =
            await _tryPlugin(
              () => channel.invokeListMethod<dynamic>('sharedFileInfo', {
                'uris': uris,
              }),
            ) ??
            files;
      }
      final share = IncomingShare.parse({'text': text, 'files': files});
      if (share != null) receive(share);
    });
  }

  Future<void> shareFile(SharedFileLease lease, String mimeType) async {
    if (!supported) {
      throw PlatformException(
        code: 'unsupported',
        message: 'System sharing is unavailable on this platform.',
      );
    }
    await channel.invokeMethod<void>('share', {
      'path': lease.file.path,
      'mimeType': mimeType,
    });
  }

  Future<void> shareFiles(List<SharedFileLease> leases, String mimeType) async {
    if (leases.length == 1) return shareFile(leases.single, mimeType);
    if (!supported || leases.isEmpty) {
      throw PlatformException(
        code: 'unsupported',
        message: 'System sharing is unavailable.',
      );
    }
    await channel.invokeMethod<void>('share', {
      'paths': [for (final lease in leases) lease.file.path],
      'mimeType': mimeType,
    });
  }

  Future<Uint8List> readIncoming(
    IncomingSharedFile file, {
    required bool Function() authorized,
  }) async {
    void checkAuthorized() {
      if (_closed || !authorized()) {
        throw PlatformException(
          code: 'stale',
          message: 'The conversation changed.',
        );
      }
    }

    void checkSize(int bytes) {
      if (bytes > maxIncomingBytes) {
        throw PlatformException(
          code: 'too_large',
          message: 'The shared file exceeds 50 MB.',
        );
      }
    }

    if (!supported) {
      throw PlatformException(
        code: 'stale',
        message: 'The conversation changed.',
      );
    }
    checkAuthorized();
    final uri = _parseContentUri(file.uri);
    if (uri == null) {
      throw PlatformException(code: 'invalid', message: 'Invalid shared file.');
    }
    checkSize(file.sizeBytes ?? 0);
    final reader = StreamIterator(_readContent(uri));
    _readers.add(reader);
    final bytes = BytesBuilder(copy: false);
    try {
      while (await reader.moveNext()) {
        checkAuthorized();
        checkSize(bytes.length + reader.current.length);
        bytes.add(reader.current);
      }
      checkAuthorized();
      return bytes.takeBytes();
    } finally {
      _readers.remove(reader);
      await reader.cancel();
    }
  }

  Future<SharedFileLease?> _stageShare({
    required String filename,
    required bool Function() authorized,
    required Future<void> Function(File file) write,
    CancelToken? cancel,
  }) async {
    bool active() => authorized() && cancel?.isCancelled != true;
    if (!supported || !active()) return null;
    final root = await _stagingDirectory();
    final folder = await Directory(
      p.join(
        root.path,
        'raft-share',
        'share-${DateTime.now().microsecondsSinceEpoch}',
      ),
    ).create(recursive: true);
    final file = File(
      p.join(folder.path, AttachmentFiles.safeFilename(filename)),
    );
    try {
      await write(file);
      if (!active()) {
        await folder.delete(recursive: true);
        return null;
      }
      return SharedFileLease(file);
    } catch (_) {
      if (await folder.exists()) await folder.delete(recursive: true);
      rethrow;
    }
  }

  Future<SharedFileLease?> prepareBytes(
    Uint8List bytes, {
    required String filename,
    required bool Function() authorized,
  }) => _stageShare(
    filename: filename,
    authorized: authorized,
    write: (file) => file.writeAsBytes(bytes, flush: true),
  );

  Future<SharedFileLease?> prepareFile(
    File source, {
    required String filename,
    required bool Function() authorized,
  }) => _stageShare(
    filename: filename,
    authorized: authorized,
    write: (file) => source.copy(file.path),
  );

  Future<SharedFileLease?> prepareAttachment({
    required String url,
    required String filename,
    required CancelToken cancel,
    required bool Function() authorized,
    required void Function(int, int) onProgress,
  }) => _stageShare(
    filename: filename,
    authorized: authorized,
    cancel: cancel,
    write: (file) => _dio.download(
      AttachmentFiles.attachmentUri(url).toString(),
      file.path,
      cancelToken: cancel,
      onReceiveProgress: onProgress,
    ),
  );

  Future<void> dispose() async {
    _closed = true;
    _receiver = null;
    _pending.clear();
    _deliveredInboxTokens.clear();
    await _intentSubscription?.cancel();
    await Future.wait(_readers.toList().map((reader) => reader.cancel()));
    _readers.clear();
  }
}
