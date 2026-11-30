import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:raft_client/system_proxy.dart';

import 'attachment_player.dart';
import 'desktop_cache_scope.dart';
import 'video_cache_proxy.dart';

const bool kVideoCacheEnabled = true;
const Duration kVideoCacheStartBudget = Duration(milliseconds: 250);
const int kVideoCacheMaxBytes = 500 * 1024 * 1024;

@immutable
class VideoCacheAccount {
  VideoCacheAccount(String origin, this.principal)
    : origin = _trimOrigin(origin);

  static String _trimOrigin(String origin) =>
      origin.endsWith('/') ? origin.substring(0, origin.length - 1) : origin;

  final String origin, principal;
  String get segment => segmentOf(origin, principal);

  static String segmentOf(String origin, String principal) => sha256
      .convert(utf8.encode(jsonEncode([_trimOrigin(origin), principal])))
      .toString()
      .substring(0, 40);

  @override
  bool operator ==(Object other) =>
      other is VideoCacheAccount &&
      other.origin == origin &&
      other.principal == principal;
  @override
  int get hashCode => Object.hash(origin, principal);
}

class VideoCache {
  VideoCache._();

  @visibleForTesting
  static bool? debugEnabled;
  static bool get enabled => debugEnabled ?? kVideoCacheEnabled;
  @visibleForTesting
  static Directory? debugRoot;
  @visibleForTesting
  static Future<void>? debugStartGate;
  @visibleForTesting
  static int? debugMaxBytes;
  @visibleForTesting
  static HttpClient Function()? debugClientFactory;
  @visibleForTesting
  static void Function(String line)? debugTrace;
  @visibleForTesting
  static Future<VideoCacheProxy>? debugRunning(VideoCacheAccount account) =>
      _proxies[account.segment];
  @visibleForTesting
  static int get debugStarted => _started;

  static int _started = 0;
  static final _proxies = <String, Future<VideoCacheProxy>>{};
  static final _sizes = <String, _CacheSize>{};

  static _CacheSize _sizeOf(VideoCacheAccount a) =>
      _sizes.putIfAbsent(a.segment, _CacheSize.new);

  static ValueListenable<int?> watchSize(VideoCacheAccount account) {
    final size = _sizeOf(account);
    unawaited(sizeBytes(account).then((_) {}, onError: (_) {}));
    return size;
  }

  static Future<Directory> _root() async {
    if (debugRoot != null) return debugRoot!;
    final base =
        await (DesktopCacheScope.directory('media') ??
            getApplicationCacheDirectory());
    return Directory(p.join(base.path, 'raft-video'));
  }

  static Future<Directory> directoryOf(VideoCacheAccount account) async =>
      Directory(p.join((await _root()).path, account.segment));

  static Future<VideoCacheProxy> proxy(VideoCacheAccount account) {
    final key = account.segment;
    return _proxies[key] ??= _start(account).catchError((Object error) {
      _proxies.remove(key);
      throw error;
    });
  }

  static Future<VideoCacheProxy> _start(VideoCacheAccount account) async {
    await debugStartGate;
    final size = _sizeOf(account);
    final proxy =
        VideoCacheProxy(
            directory: await directoryOf(account),
            maxBytes: debugMaxBytes ?? kVideoCacheMaxBytes,
            clientFactory:
                debugClientFactory ??
                () => SystemProxy.instance.createHttpClient(),
          )
          ..trace = debugTrace
          ..onSizeChanged = (bytes) => size.value = bytes;
    await proxy.start();
    _started++;
    return proxy;
  }

  static Future<AttachmentSource> route(AttachmentSource source) async {
    final url = source.url, account = source.cacheAccount;
    if (!enabled ||
        account == null ||
        url == null ||
        !url.scheme.startsWith('http')) {
      return source;
    }
    try {
      final local = await _ready(
        account,
        source,
        url,
      ).timeout(kVideoCacheStartBudget);
      return AttachmentSource.network(local, start: source.start);
    } on Object catch (error) {
      debugPrint('raft.media: video cache unavailable ($error)');
      return source;
    }
  }

  static Future<Uri> _ready(
    VideoCacheAccount account,
    AttachmentSource source,
    Uri url,
  ) async {
    final p = await proxy(account);
    await SystemProxy.instance.ready(url);
    return p.register(
      source.cacheKey ?? '${url.host}${url.path}',
      url,
      headers: source.headers,
    );
  }

  static Future<int> sizeBytes(VideoCacheAccount account) async {
    final running = _proxies[account.segment];
    if (running != null) {
      try {
        final bytes = (await running).totalBytes;
        return _sizeOf(account).value = bytes;
      } on Object {
        // Fall through to folder scan.
      }
    }
    final bytes = await _folderSize(await directoryOf(account));
    return _sizeOf(account).value = bytes;
  }

  static Future<void> clear(VideoCacheAccount account) async {
    final running = _proxies[account.segment];
    if (running != null) {
      try {
        await (await running).clear();
        return;
      } on Object {
        // Fall through to folder delete.
      }
    }
    await _deleteFolder(await directoryOf(account));
    _sizeOf(account).value = 0;
  }

  static Future<void> purgeAccount(String origin, String principal) async {
    final account = VideoCacheAccount(origin, principal);
    await _closeSilently(_proxies.remove(account.segment));
    await _deleteFolder(await directoryOf(account));
    _sizeOf(account).value = 0;
  }

  static Future<void> _closeSilently(Future<VideoCacheProxy>? f) async {
    if (f == null) return;
    try {
      await (await f).close();
    } on Object {
      // Never started.
    }
  }

  static Future<int> removeOrphanAccounts(
    Iterable<(String origin, String principal)> keep,
  ) async {
    final names = {
      for (final (o, pr) in keep) VideoCacheAccount.segmentOf(o, pr),
    };
    final root = await _root();
    if (!await root.exists()) return 0;
    var removed = 0;
    try {
      await for (final entity in root.list(followLinks: false)) {
        final name = p.basename(entity.path);
        if (names.contains(name) || _proxies.containsKey(name)) continue;
        await _deleteFolder(Directory(entity.path));
        removed++;
      }
    } on FileSystemException {
      // Next start retries.
    }
    return removed;
  }

  static Future<int> _folderSize(Directory folder) async {
    var total = 0;
    try {
      if (!await folder.exists()) return 0;
      await for (final e in folder.list(recursive: true, followLinks: false)) {
        if (e is File && e.path.endsWith('.chunk')) total += await e.length();
      }
    } on FileSystemException {
      // Whatever was counted.
    }
    return total;
  }

  static Future<void> _deleteFolder(Directory folder) async {
    for (var i = 0; i < 3; i++) {
      try {
        if (await folder.exists()) await folder.delete(recursive: true);
        return;
      } on FileSystemException {
        await Future<void>.delayed(Duration(milliseconds: 50 << i));
      }
    }
  }

  @visibleForTesting
  static Future<void> debugReset() async {
    final running = List.of(_proxies.values);
    _proxies.clear();
    _sizes.clear();
    for (final p in running) {
      await _closeSilently(p);
    }
    _started = 0;
    debugStartGate = null;
  }
}

class _CacheSize implements ValueListenable<int?> {
  int? _value;
  final _listeners = <VoidCallback>[];
  @override
  int? get value => _value;
  set value(int? next) {
    if (next == _value) return;
    _value = next;
    for (final l in List.of(_listeners)) {
      l();
    }
  }

  @override
  void addListener(VoidCallback listener) => _listeners.add(listener);
  @override
  void removeListener(VoidCallback listener) => _listeners.remove(listener);
}
