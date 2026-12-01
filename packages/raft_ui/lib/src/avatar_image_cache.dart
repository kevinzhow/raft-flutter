import 'dart:async';
import 'dart:collection';
import 'dart:io' show HttpClient, HttpClientResponse, HttpHeaders, HttpStatus;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'sized_image.dart' show RaftSizedImageKey;

bool _volatileParameter(String name) {
  final n = name.toLowerCase();
  return n.startsWith('x-amz-') ||
      n.startsWith('x-goog-') ||
      n.startsWith('x-ms-') ||
      const {
        'signature',
        'sig',
        'expires',
        'expiry',
        'exp',
        'token',
        'access_token',
        'policy',
        'key-pair-id',
        'se',
        'sp',
        'sv',
        'sr',
        'skoid',
        'sktid',
        'st',
        'ske',
        'sks',
        'skv',
      }.contains(n);
}

String raftStableImageKey(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null || !uri.hasScheme) return url;
  final kept =
      [
        for (final e in uri.queryParametersAll.entries)
          if (!_volatileParameter(e.key))
            for (final v in e.value) MapEntry(e.key, v),
      ]..sort(
        (a, b) => a.key == b.key
            ? a.value.compareTo(b.value)
            : a.key.compareTo(b.key),
      );
  final query = kept.map(
    (e) =>
        '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}',
  );
  return Uri(
    scheme: uri.scheme.toLowerCase(),
    userInfo: uri.userInfo,
    host: uri.host.toLowerCase(),
    port: uri.hasPort ? uri.port : null,
    path: uri.path,
    query: query.isEmpty ? null : query.join('&'),
  ).toString();
}

int raftBucketExtent(int extent) {
  final step = extent <= 144 ? 12 : 48;
  return (extent + step - 1) ~/ step * step;
}

class RaftStoredImage {
  const RaftStoredImage(
    this.bytes, {
    required this.expires,
    this.etag,
    this.lastModified,
  });
  final Uint8List bytes;
  final DateTime expires;
  final String? etag, lastModified;

  bool get canRevalidate => etag != null || lastModified != null;
}

abstract interface class RaftImageByteStore {
  Future<RaftStoredImage?> readEntry(String key);

  Future<void> write(
    String key,
    Uint8List bytes, {
    Duration? maxAge,
    String? etag,
    String? lastModified,
  });

  Future<void> touch(
    String key, {
    Duration? maxAge,
    String? etag,
    String? lastModified,
  });
}

class RaftFetchedImage {
  const RaftFetchedImage(
    this.bytes, {
    this.maxAge,
    this.etag,
    this.lastModified,
    this.noStore = false,
  }) : notModified = false;

  RaftFetchedImage.notModified({this.maxAge, this.etag, this.lastModified})
    : bytes = Uint8List(0),
      noStore = false,
      notModified = true;

  final Uint8List bytes;
  final Duration? maxAge;
  final String? etag, lastModified;

  final bool noStore;
  final bool notModified;

  bool get canRevalidate => etag != null || lastModified != null;
}

typedef RaftImageFetcher = Future<RaftFetchedImage> Function(String url);

typedef RaftImageRevalidator = Future<RaftFetchedImage> Function(
  String url, {
  String? etag,
  String? lastModified,
});

Duration? raftCacheControlMaxAge(String? header) {
  if (header == null) return null;
  Duration? result;
  var immutable = false;
  for (final raw in header.split(',')) {
    final directive = raw.trim().toLowerCase();
    if (directive == 'no-store' || directive == 'no-cache') {
      return Duration.zero;
    }
    if (directive == 'immutable') immutable = true;
    if (directive.startsWith('max-age=')) {
      final seconds = int.tryParse(directive.substring(8).replaceAll('"', ''));
      if (seconds != null && seconds >= 0) result = Duration(seconds: seconds);
    }
  }
  if (result != null) return result;
  return immutable ? const Duration(days: 3650) : null;
}

bool raftCacheControlNoStore(String? header) =>
    header != null &&
    header.split(',').any((d) => d.trim().toLowerCase() == 'no-store');

class RaftImageHttpError implements Exception {
  const RaftImageHttpError(this.statusCode);
  final int statusCode;
  @override
  String toString() => 'RaftImageHttpError($statusCode)';
}

class _Validity {
  const _Validity(this.expires, {this.etag, this.lastModified});
  final DateTime expires;
  final String? etag, lastModified;
  bool get canRevalidate => etag != null || lastModified != null;
}

class RaftImageBytes {
  static const defaultMemoryBudgetBytes = 8 * 1024 * 1024;

  RaftImageBytes({
    RaftImageFetcher? fetcher,
    RaftImageRevalidator? revalidator,
    this.store,
    this.memoryBudgetBytes = defaultMemoryBudgetBytes,
    this.maxEntryBytes = 4 * 1024 * 1024,
    this.clientErrorMemory = const Duration(minutes: 10),
    this.transientErrorMemory = const Duration(minutes: 1),
    this.revalidateInterval = const Duration(minutes: 10),
    this.freshnessCap = const Duration(days: 14),
    this.unknownFreshness = const Duration(hours: 1),
    DateTime Function()? now,
  }) : fetcher = fetcher ?? _fetchWithFlutterClient,
       revalidator =
           revalidator ??
           (fetcher == null ? _revalidateWithFlutterClient : null),
       _now = now ?? DateTime.now;

  static RaftImageBytes instance = RaftImageBytes();

  RaftImageFetcher fetcher;

  RaftImageRevalidator? revalidator;
  RaftImageByteStore? store;
  final int memoryBudgetBytes, maxEntryBytes;

  final Duration clientErrorMemory, transientErrorMemory;

  final Duration revalidateInterval;

  final Duration freshnessCap, unknownFreshness;
  final DateTime Function() _now;

  final _memory = LinkedHashMap<String, Uint8List>();
  final _validity = <String, _Validity>{};
  var _memoryBytes = 0;
  final _inFlight = <String, Future<Uint8List>>{};
  final _failures = <String, ({DateTime until, Object error})>{};
  final _revalidating = <String>{};
  final _writes = <Future<void>>{};
  final _lastRevalidation = <String, DateTime>{};
  final _revisions = <String, int>{};
  final _changeListeners = <void Function(String key)>[];

  int fetchCount = 0;

  int revalidationCount = 0;

  int get memoryEntries => _memory.length;
  int get memoryBytes => _memoryBytes;

  @visibleForTesting
  Future<void> settled() async {
    while (_revalidating.isNotEmpty || _writes.isNotEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
  }

  int revisionOf(String stableKey) => _revisions[stableKey] ?? 0;

  void addChangeListener(void Function(String key) listener) =>
      _changeListeners.add(listener);
  void removeChangeListener(void Function(String key) listener) =>
      _changeListeners.remove(listener);

  Future<Uint8List> load(String url) {
    final key = raftStableImageKey(url);
    final hit = _memory.remove(key);
    if (hit != null) {
      _memory[key] = hit; // most recent last
      _revalidateIfStale(key, url);
      return SynchronousFuture(hit);
    }
    final failure = _failures[key];
    if (failure != null) {
      if (_now().isBefore(failure.until)) {
        return Future<Uint8List>.error(failure.error);
      }
      _failures.remove(key);
    }
    return _inFlight[key] ??= _fill(key, url).whenComplete(() {
      _inFlight.remove(key);
    });
  }

  void noteUse(String url) {
    final key = raftStableImageKey(url);
    if (_validity.containsKey(key)) _revalidateIfStale(key, url);
  }

  DateTime _freshUntil(Duration? maxAge) {
    final granted = maxAge ?? unknownFreshness;
    return _now().add(granted < freshnessCap ? granted : freshnessCap);
  }

  Future<Uint8List> _fill(String key, String url) async {
    final persisted = store;
    if (persisted != null) {
      try {
        final stored = await persisted.readEntry(key);
        if (stored != null && stored.bytes.isNotEmpty) {
          _remember(
            key,
            stored.bytes,
            _Validity(
              stored.expires,
              etag: stored.etag,
              lastModified: stored.lastModified,
            ),
          );
          _revalidateIfStale(key, url);
          return stored.bytes;
        }
      } catch (_) {}
    }
    try {
      fetchCount++;
      final fetched = await fetcher(url);
      final bytes = fetched.bytes;
      _lastRevalidation[key] = _now();
      _remember(key, bytes, _validityOf(fetched));
      _persist(key, fetched);
      return bytes;
    } catch (error) {
      final client =
          error is RaftImageHttpError &&
          error.statusCode >= 400 &&
          error.statusCode < 500 &&
          error.statusCode != HttpStatus.requestTimeout &&
          error.statusCode != HttpStatus.tooManyRequests;
      _failures[key] = (
        until: _now().add(client ? clientErrorMemory : transientErrorMemory),
        error: error,
      );
      rethrow;
    }
  }

  _Validity _validityOf(RaftFetchedImage fetched) => _Validity(
    _freshUntil(fetched.maxAge),
    etag: fetched.etag,
    lastModified: fetched.lastModified,
  );

  void _persist(String key, RaftFetchedImage fetched) {
    final persisted = store;
    if (persisted == null || fetched.noStore) return;
    if (fetched.maxAge == Duration.zero && !fetched.canRevalidate) return;
    late final Future<void> write;
    write = Future<void>.sync(
      () => persisted.write(
        key,
        fetched.bytes,
        maxAge: fetched.maxAge,
        etag: fetched.etag,
        lastModified: fetched.lastModified,
      ),
    ).catchError((Object _) {}).whenComplete(() => _writes.remove(write));
    _writes.add(write);
  }

  void _revalidateIfStale(String key, String url) {
    final validity = _validity[key];
    final send = revalidator;
    if (send == null ||
        validity == null ||
        !validity.canRevalidate ||
        _revalidating.contains(key)) {
      return;
    }
    final now = _now();
    if (now.isBefore(validity.expires)) return;
    final last = _lastRevalidation[key];
    if (last != null && now.difference(last) < revalidateInterval) return;
    if (_lastRevalidation.length > 512) {
      _lastRevalidation.removeWhere(
        (_, at) => now.difference(at) >= revalidateInterval,
      );
    }
    _lastRevalidation[key] = now;
    _revalidating.add(key);
    unawaited(
      _revalidate(key, url, send, validity).whenComplete(() {
        _revalidating.remove(key);
      }),
    );
  }

  Future<void> _revalidate(
    String key,
    String url,
    RaftImageRevalidator send,
    _Validity was,
  ) async {
    try {
      revalidationCount++;
      final answer = await send(
        url,
        etag: was.etag,
        lastModified: was.lastModified,
      );
      if (answer.notModified) {
        final expires = _freshUntil(answer.maxAge);
        final etag = answer.etag ?? was.etag;
        final lastModified = answer.lastModified ?? was.lastModified;
        if (_validity.containsKey(key)) {
          _validity[key] = _Validity(
            expires,
            etag: etag,
            lastModified: lastModified,
          );
        }
        final persisted = store;
        if (persisted != null && !answer.noStore) {
          await persisted.touch(
            key,
            maxAge: answer.maxAge,
            etag: answer.etag,
            lastModified: answer.lastModified,
          );
        }
        return;
      }
      final old = _memory[key];
      final same = old != null && listEquals(old, answer.bytes);
      _remember(key, answer.bytes, _validityOf(answer));
      _persist(key, answer);
      if (!same) {
        final revision = _revisions[key] = revisionOf(key) + 1;
        RaftHotImages.instance.releaseWhere((held) {
          if (held is! RaftSizedImageKey) return false;
          final source = held.source;
          return source is RaftAvatarImageKey &&
              source.stable == key &&
              source.revision != revision;
        });
        for (final listener in List.of(_changeListeners)) {
          listener(key);
        }
      }
    } catch (_) {}
  }

  void _remember(String key, Uint8List bytes, _Validity validity) {
    if (bytes.length > maxEntryBytes) return;
    final old = _memory.remove(key);
    if (old != null) _memoryBytes -= old.length;
    _memory[key] = bytes;
    _validity[key] = validity;
    _memoryBytes += bytes.length;
    while (_memoryBytes > memoryBudgetBytes && _memory.length > 1) {
      _dropOldest();
    }
  }

  void _dropOldest() {
    final oldest = _memory.keys.first;
    _memoryBytes -= _memory.remove(oldest)!.length;
    _validity.remove(oldest);
  }

  void forgetFailures() => _failures.clear();

  void clearMemory() {
    trimMemory(0);
    _lastRevalidation.clear();
  }

  void trimMemory(int maxBytes) {
    while (_memoryBytes > maxBytes && _memory.isNotEmpty) {
      _dropOldest();
    }
  }

  static HttpClient? _client;

  @visibleForTesting
  static void resetClient() {
    _client?.close(force: true);
    _client = null;
  }

  static Future<RaftFetchedImage> _fetchWithFlutterClient(String url) =>
      _revalidateWithFlutterClient(url);

  static Future<RaftFetchedImage> _revalidateWithFlutterClient(
    String url, {
    String? etag,
    String? lastModified,
  }) async {
    // ignore: raft_lints/avoid_unproxied_network_client -- Resolves through HttpOverrides.global (SystemProxy.installGlobally), exactly like Flutter's NetworkImage; the app replaces it with SystemProxy.createHttpClient.
    final client = _client ??= HttpClient();
    final request = await client.getUrl(Uri.parse(url));
    if (etag != null) request.headers.set(HttpHeaders.ifNoneMatchHeader, etag);
    if (lastModified != null) {
      request.headers.set(HttpHeaders.ifModifiedSinceHeader, lastModified);
    }
    final HttpClientResponse response = await request.close();
    final cacheControl = response.headers.value(HttpHeaders.cacheControlHeader);
    final tag = response.headers.value(HttpHeaders.etagHeader);
    final modified = response.headers.value(HttpHeaders.lastModifiedHeader);
    if (response.statusCode == HttpStatus.notModified) {
      await response.drain<void>();
      return RaftFetchedImage.notModified(
        maxAge: raftCacheControlMaxAge(cacheControl),
        etag: tag,
        lastModified: modified,
      );
    }
    if (response.statusCode != HttpStatus.ok) {
      await response.drain<void>();
      throw RaftImageHttpError(response.statusCode);
    }
    return RaftFetchedImage(
      await consolidateHttpClientResponseBytes(response),
      maxAge: raftCacheControlMaxAge(cacheControl),
      etag: tag,
      lastModified: modified,
      noStore: raftCacheControlNoStore(cacheControl),
    );
  }
}

class RaftHotImages {
  RaftHotImages({
    this.maxEntries = defaultMaxEntries,
    this.maxBytes = defaultMaxBytes,
  });

  static const defaultMaxEntries = 384;
  static const defaultMaxBytes = 24 * 1024 * 1024;

  static final RaftHotImages instance = RaftHotImages();

  final int maxEntries, maxBytes;
  final _held =
      LinkedHashMap<
        Object,
        ({
          ImageStreamCompleter completer,
          ImageStreamCompleterHandle handle,
          int bytes,
        })
      >();
  var _bytes = 0;

  int get length => _held.length;
  int get estimatedBytes => _bytes;
  bool holds(Object key) => _held.containsKey(key);

  ImageStreamCompleter? completerFor(Object key) {
    final entry = _held.remove(key);
    if (entry == null) return null;
    _held[key] = entry;
    return entry.completer;
  }

  void touch(Object key) => completerFor(key);

  void hold(Object key, ImageStreamCompleter completer, int estimatedBytes) {
    release(key);
    _held[key] = (
      completer: completer,
      handle: completer.keepAlive(),
      bytes: estimatedBytes,
    );
    _bytes += estimatedBytes;
    while (_held.length > maxEntries ||
        (_bytes > maxBytes && _held.length > 1)) {
      release(_held.keys.first);
    }
  }

  void releaseWhere(bool Function(Object key) test) {
    final cache = PaintingBinding.instance.imageCache;
    for (final key in _held.keys.where(test).toList()) {
      cache.evict(key, includeLive: false);
      release(key);
    }
  }

  void release(Object key) {
    final entry = _held.remove(key);
    if (entry == null) return;
    _bytes -= entry.bytes;
    entry.handle.dispose();
  }

  void trimTo({int maxEntries = 64, int maxBytes = 4 * 1024 * 1024}) {
    while (_held.length > maxEntries ||
        (_bytes > maxBytes && _held.length > 1)) {
      release(_held.keys.first);
    }
  }

  void evictAll() {
    final cache = PaintingBinding.instance.imageCache;
    for (final key in _held.keys.toList()) {
      cache.evict(key, includeLive: true);
    }
    releaseAll();
  }

  void releaseAll() {
    for (final entry in _held.values) {
      entry.handle.dispose();
    }
    _held.clear();
    _bytes = 0;
  }
}

@immutable
class RaftAvatarImageKey {
  const RaftAvatarImageKey(this.stable, [this.revision = 0]);
  final String stable;

  final int revision;
  @override
  bool operator ==(Object other) =>
      other is RaftAvatarImageKey &&
      other.stable == stable &&
      other.revision == revision;
  @override
  int get hashCode => Object.hash(stable, revision);
}

@immutable
class RaftAvatarImageProvider extends ImageProvider<RaftAvatarImageKey> {
  RaftAvatarImageProvider(this.url, {RaftImageBytes? bytes})
    : _bytes = bytes,
      stable = raftStableImageKey(url);

  final String url;

  final String stable;
  final RaftImageBytes? _bytes;

  RaftImageBytes get service => _bytes ?? RaftImageBytes.instance;

  @override
  Future<RaftAvatarImageKey> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(RaftAvatarImageKey(stable, service.revisionOf(stable)));

  @override
  void resolveStreamForKey(
    ImageConfiguration configuration,
    ImageStream stream,
    RaftAvatarImageKey key,
    ImageErrorListener handleError,
  ) {
    super.resolveStreamForKey(configuration, stream, key, handleError);
    service.noteUse(url);
  }

  @override
  ImageStreamCompleter loadImage(
    RaftAvatarImageKey key,
    ImageDecoderCallback decode,
  ) => MultiFrameImageStreamCompleter(
    codec: _codec(decode),
    scale: 1.0,
    debugLabel: 'avatar ${key.stable}',
  );

  Future<ui.Codec> _codec(ImageDecoderCallback decode) async {
    final bytes = await service.load(url);
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    return decode(buffer);
  }

  @override
  bool operator ==(Object other) =>
      other is RaftAvatarImageProvider && other.stable == stable;
  @override
  int get hashCode => stable.hashCode;
  @override
  String toString() => 'RaftAvatarImageProvider($stable)';
}
