import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

sealed class RangeRequest {
  const RangeRequest();
}

class FullRange extends RangeRequest {
  const FullRange();
}

class SliceRange extends RangeRequest {
  const SliceRange(this.start, this.end);
  final int start, end;
  int get length => end - start + 1;
  @override
  bool operator ==(Object other) =>
      other is SliceRange && other.start == start && other.end == end;
  @override
  int get hashCode => Object.hash(start, end);
  @override
  String toString() => 'SliceRange($start-$end)';
}

class UnsatisfiableRange extends RangeRequest {
  const UnsatisfiableRange();
}

final _rangeUnitRe = RegExp(r'^\s*bytes\s*=\s*(.*?)\s*$', caseSensitive: false);
final _rangeSpecRe = RegExp(r'^(\d*)\s*-\s*(\d*)$');
final _extRe = RegExp(r'^\.[a-z0-9]+$');
final _emptyRangeRe = RegExp(r'^bytes\s+\*/0$');
final _contentRangeRe = RegExp(r'^bytes\s+(\d+)-(\d+)/(\d+)$');

RangeRequest parseRangeHeader(String? header, int total) {
  if (header == null) return const FullRange();
  final spec = _rangeUnitRe.firstMatch(header)?.group(1);
  if (spec == null || spec.contains(',')) return const FullRange();
  final parts = _rangeSpecRe.firstMatch(spec);
  if (parts == null) return const FullRange();
  final first = parts.group(1)!, last = parts.group(2)!;
  if (first.isEmpty && last.isEmpty) return const FullRange();
  if (first.isEmpty) {
    final n = int.tryParse(last);
    if (n == 0 || total == 0) return const UnsatisfiableRange();
    return SliceRange(n == null || n >= total ? 0 : total - n, total - 1);
  }
  final start = int.tryParse(first);
  if (start == null || start >= total) return const UnsatisfiableRange();
  if (last.isEmpty) return SliceRange(start, total - 1);
  final end = int.tryParse(last);
  if (end != null && end < start) return const FullRange();
  return SliceRange(start, end == null ? total - 1 : math.min(end, total - 1));
}

class VideoCacheUpstreamError implements Exception {
  const VideoCacheUpstreamError(this.status);
  final int status;
  @override
  String toString() => 'VideoCacheUpstreamError($status)';
}

class _Cancelled implements Exception {
  const _Cancelled();
  @override
  String toString() => 'cancelled';
}

class _Uncacheable implements Exception {
  const _Uncacheable();
}

class _TransientUpstream implements Exception {
  const _TransientUpstream(this.message);
  final String message;
  @override
  String toString() => message;
}

class _Meta {
  _Meta(this.total, this.contentType, this.etag, this.ranges);
  final int total;
  final String contentType;
  final String? etag;
  final bool ranges;

  Map<String, Object?> toJson() => {
    'total': total,
    'contentType': contentType,
    'etag': etag,
    'ranges': ranges,
  };

  static _Meta? fromJson(Object? j) {
    if (j is! Map) return null;
    final t = j['total'], c = j['contentType'], e = j['etag'];
    if (t is! int || t < 0 || c is! String) return null;
    return _Meta(t, c, e is String ? e : null, j['ranges'] != false);
  }
}

class _Download {
  _Download(this.index, this.length);
  final int index, length;
  Uint8List? _buf;
  int filled = 0;
  Object? error;
  final _waiters = <Completer<void>>[];

  bool get complete => filled == length;
  bool get settled => complete || error != null;
  Uint8List view(int from, int to) => Uint8List.sublistView(_buf!, from, to);

  void write(int at, Uint8List data, int from, int count) {
    (_buf ??= Uint8List(length)).setRange(at, at + count, data, from);
    filled = at + count;
    _wake();
  }

  void fail(Object cause) {
    if (settled) return;
    error = cause;
    _wake();
  }

  Future<void> changed() {
    final c = Completer<void>();
    _waiters.add(c);
    return c.future;
  }

  void _wake() {
    final ws = List.of(_waiters);
    _waiters.clear();
    for (final w in ws) {
      w.complete();
    }
  }
}

class _Chunk {
  _Chunk(this.hash, this.index, this.size);
  final String hash;
  final int index, size;
  int pins = 0;
  DateTime touched = DateTime.now();
}

class _Reader {
  int position = 0;
  bool wrote = false;
}

class _Entry {
  _Entry(this.key, this.hash, this.name, this.upstream, this.headers);
  final String key, hash, name;
  Uri upstream;
  Map<String, String> headers;
  _Meta? meta;
  Future<_Meta>? metaLoad;
  bool uncacheable = false;
  final inflight = <int, _Download>{};
  final sessions = <_Session>{};
  final readers = <_Reader>{};
}

class _Session {
  _Session(this.entry, this.first, this.last, this.probe);
  final _Entry entry;
  final int first;
  int last;
  final bool probe;
  final plan = <int, _Download>{};
  StreamSubscription<List<int>>? _sub;
  HttpClientRequest? _req;
  bool cancelled = false;
  final finished = Completer<void>();
}

void _ignore(Future<Object?> f) => unawaited(f.then((_) {}, onError: (_) {}));

class VideoCacheProxy {
  VideoCacheProxy({
    required this.directory,
    required this.clientFactory,
    this.maxBytes = defaultMaxBytes,
    this.chunkSize = defaultChunkSize,
    this.windowChunks = 4,
    this.readAheadChunks = 2,
    this.urlHost = '127.0.0.1',
    this.stallTimeout = const Duration(seconds: 30),
    this.maxRetries = 3,
    this.retryBackoff = const Duration(milliseconds: 250),
    this.maxWriteFailures = 3,
    @visibleForTesting this.writeFile,
    @visibleForTesting this.deleteFile,
  }) : assert(chunkSize > 0 && windowChunks > 0 && readAheadChunks > 0);

  static const userAgent = 'RaftVideoCache/1';
  static const defaultMaxBytes = 500 * 1024 * 1024;
  static const defaultChunkSize = 1024 * 1024;
  static const _deleteAttempts = 3;
  static const _deleteDelay = Duration(milliseconds: 40);

  final Directory directory;
  final HttpClient Function() clientFactory;
  int maxBytes;
  final int chunkSize, windowChunks, readAheadChunks, maxRetries;
  final int maxWriteFailures;
  final Duration retryBackoff, stallTimeout;
  final String urlHost;
  final Future<void> Function(File file, Uint8List bytes)? writeFile;
  final Future<void> Function(File file)? deleteFile;

  HttpServer? _server;
  late final String _token = _newToken();
  HttpClient? _client;
  final _entries = <String, _Entry>{};
  final _byName = <String, _Entry>{};
  final _index = <String, _Chunk>{};
  final _perEntry = <String, int>{};
  final _commits = <Future<void>>{};
  final _undeleted = <String, int>{};
  final _clock = Stopwatch()..start();
  final _jitter = math.Random();
  int _bytes = 0, _epoch = 0, _writeFailures = 0, _notifiedSize = -1;
  bool _suspended = false;
  Future<void> _writeTail = Future.value();

  int upstreamBytes = 0, upstreamRequests = 0, servedBytes = 0;
  void Function(String line)? trace;
  void Function(int bytes)? onSizeChanged;

  void _trace(String text) =>
      trace?.call('${_clock.elapsedMilliseconds}ms $text');

  int get port => _server!.port;
  String get token => _token;
  bool get running => _server != null;
  int get totalBytes => _bytes + _undeleted.values.fold(0, (a, b) => a + b);
  bool get cachingSuspended => _suspended;
  @visibleForTesting
  bool get isIdle =>
      _entries.values.every((e) => e.readers.isEmpty && e.sessions.isEmpty);

  void _notifySize() {
    final now = totalBytes;
    if (now == _notifiedSize) return;
    _notifiedSize = now;
    onSizeChanged?.call(now);
  }

  static String _newToken() {
    final r = math.Random.secure();
    return List.generate(
      16,
      (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  static String _hash(String key) =>
      sha256.convert(utf8.encode(key)).toString().substring(0, 32);

  Future<void> start() async {
    if (_server != null) return;
    try {
      await directory.create(recursive: true);
      await _scan();
    } on FileSystemException {
      _suspended = true;
    }
    _notifySize();
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server = server;
    server.listen((r) => unawaited(_serve(r)), onError: (Object _) {});
  }

  Future<void> _scan() async {
    final found = <(DateTime, _Chunk)>[];
    await for (final folder in directory.list(followLinks: false)) {
      if (folder is! Directory) continue;
      final hash = folder.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
      await for (final file in folder.list(followLinks: false)) {
        if (file is! File) continue;
        final name = file.uri.pathSegments.last;
        if (name.endsWith('.tmp')) {
          await _delete(file, 0);
          continue;
        }
        if (!name.endsWith('.chunk')) continue;
        final idx = int.tryParse(name.substring(0, name.length - 6));
        if (idx == null) continue;
        final stat = await file.stat();
        found.add((stat.modified, _Chunk(hash, idx, stat.size)));
      }
    }
    found.sort((a, b) => a.$1.compareTo(b.$1));
    for (final (mod, chunk) in found) {
      chunk.touched = mod;
      _index['${chunk.hash}/${chunk.index}'] = chunk;
      _bytes += chunk.size;
      _perEntry[chunk.hash] = (_perEntry[chunk.hash] ?? 0) + 1;
    }
    await _evict();
  }

  Uri register(
    String cacheKey,
    Uri upstream, {
    Map<String, String> headers = const {},
  }) {
    if (_server == null) throw StateError('VideoCacheProxy.start() not called');
    final existing = _entries[cacheKey];
    if (existing != null) {
      existing
        ..upstream = upstream
        ..headers = Map.of(headers);
      return _urlFor(existing);
    }
    final dot = upstream.path.lastIndexOf('.');
    final ext = dot >= 0 && upstream.path.length - dot <= 6
        ? upstream.path.substring(dot).toLowerCase()
        : '';
    final hash = _hash(cacheKey);
    final name = '${hash.substring(0, 16)}${_extRe.hasMatch(ext) ? ext : ''}';
    final entry = _Entry(cacheKey, hash, name, upstream, Map.of(headers));
    _entries[cacheKey] = entry;
    _byName[name] = entry;
    return _urlFor(entry);
  }

  Uri _urlFor(_Entry e) => Uri(
    scheme: 'http',
    host: urlHost,
    port: _server!.port,
    pathSegments: [_token, e.name],
  );

  void _cancelEntry(_Entry e) {
    for (final s in List.of(e.sessions)) {
      _cancel(s);
    }
  }

  void unregister(String cacheKey) {
    final entry = _entries.remove(cacheKey);
    if (entry == null) return;
    _byName.remove(entry.name);
    _cancelEntry(entry);
  }

  Future<void> clear() async {
    _epoch++;
    for (final e in _entries.values) {
      _cancelEntry(e);
      e
        ..meta = null
        ..metaLoad = null
        ..uncacheable = false;
    }
    await Future.wait(List.of(_commits));
    _index.clear();
    _perEntry.clear();
    _undeleted.clear();
    _bytes = 0;
    _writeFailures = 0;
    _suspended = false;
    if (await directory.exists()) {
      await for (final item in directory.list(followLinks: false)) {
        await _deleteTree(item);
      }
    }
    _notifySize();
  }

  Future<bool> _retryDelete(Future<void> Function() op) async {
    for (var i = 0; i < _deleteAttempts; i++) {
      try {
        await op();
        return true;
      } on PathNotFoundException {
        return true;
      } on FileSystemException {
        if (i + 1 < _deleteAttempts) {
          await Future<void>.delayed(_deleteDelay * (1 << i));
        }
      }
    }
    return false;
  }

  Future<void> _deleteTree(FileSystemEntity item) async {
    if (await _retryDelete(() => item.delete(recursive: true))) return;
    try {
      await for (final f in Directory(item.path).list(recursive: true)) {
        if (f is File) _undeleted[f.path] = await f.length();
      }
    } on FileSystemException {
      // Handled by next scan.
    }
  }

  Future<void> flushWrites() async {
    while (_commits.isNotEmpty) {
      await Future.wait(List.of(_commits));
    }
  }

  Future<void> close() async {
    final server = _server;
    _server = null;
    for (final e in _entries.values) {
      _cancelEntry(e);
    }
    await server?.close(force: true);
    _client?.close(force: true);
    _client = null;
    await Future.wait(List.of(_commits));
  }

  bool _tokenMatches(String given) {
    final a = utf8.encode(given), b = utf8.encode(_token);
    var diff = a.length ^ b.length;
    for (var i = 0; i < b.length; i++) {
      diff |= (i < a.length ? a[i] : 0) ^ b[i];
    }
    return diff == 0;
  }

  Future<void> _serve(HttpRequest req) async {
    final res = req.response;
    final reader = _Reader();
    try {
      final segs = req.uri.pathSegments;
      if (segs.length != 2 || !_tokenMatches(segs[0])) {
        return await _reply(res, HttpStatus.notFound);
      }
      final entry = _byName[segs[1]];
      if (entry == null) return await _reply(res, HttpStatus.notFound);
      if (req.method != 'GET' && req.method != 'HEAD') {
        res.headers.set(HttpHeaders.allowHeader, 'GET, HEAD');
        return await _reply(res, HttpStatus.methodNotAllowed);
      }
      final rangeHdr = req.headers.value(HttpHeaders.rangeHeader);
      _trace('${req.method} ${entry.name} range=$rangeHdr');
      if (entry.uncacheable) return await _passThrough(entry, req);
      final _Meta meta;
      try {
        meta = await _ensureMeta(entry);
      } on _Uncacheable {
        entry.uncacheable = true;
        return await _passThrough(entry, req);
      } on VideoCacheUpstreamError catch (e) {
        return await _reply(res, _playerStatus(e.status));
      } on Object {
        return await _reply(res, HttpStatus.badGateway);
      }
      _trace('  meta ready total=${meta.total}');
      final range = parseRangeHeader(rangeHdr, meta.total);
      res.headers
        ..set(HttpHeaders.acceptRangesHeader, 'bytes')
        ..set(HttpHeaders.contentTypeHeader, meta.contentType);
      if (range is UnsatisfiableRange) {
        res.headers.set(
          HttpHeaders.contentRangeHeader,
          'bytes */${meta.total}',
        );
        return await _reply(res, HttpStatus.requestedRangeNotSatisfiable);
      }
      final (start, end) = range is SliceRange
          ? (range.start, range.end)
          : (0, meta.total - 1);
      final length = meta.total == 0 ? 0 : end - start + 1;
      if (range is SliceRange) {
        res.statusCode = HttpStatus.partialContent;
        res.headers.set(
          HttpHeaders.contentRangeHeader,
          'bytes $start-$end/${meta.total}',
        );
      }
      res.contentLength = length;
      if (req.method == 'HEAD' || length == 0) {
        await res.close();
        return;
      }
      await _stream(entry, meta, req, reader, start, end);
    } on Object catch (error) {
      if (!reader.wrote) {
        try {
          res.headers.clear();
          final status = error is VideoCacheUpstreamError
              ? _playerStatus(error.status)
              : HttpStatus.badGateway;
          return await _reply(res, status);
        } on Object {
          // Fall through to closing.
        }
      }
      try {
        await res.close();
      } on Object {
        // Dropped intentionally.
      }
    }
  }

  static int _playerStatus(int s) =>
      s >= 400 && s < 500 && s != 416 ? s : HttpStatus.badGateway;

  Future<void> _reply(HttpResponse res, int status) async {
    res
      ..statusCode = status
      ..contentLength = 0;
    await res.close();
  }

  Future<void> _stream(
    _Entry entry,
    _Meta meta,
    HttpRequest req,
    _Reader reader,
    int start,
    int end,
  ) async {
    final res = req.response;
    entry.readers.add(reader);
    var gone = false;
    _ignore(res.done.whenComplete(() => gone = true));
    bool hungUp() => gone || res.connectionInfo == null;
    final firstChunk = start ~/ chunkSize, lastChunk = end ~/ chunkSize;
    final chunks = (meta.total + chunkSize - 1) ~/ chunkSize;
    try {
      for (var i = firstChunk; i <= lastChunk; i++) {
        if (hungUp()) throw const _Cancelled();
        reader.position = i;
        _reap(entry);
        final chunkStart = i * chunkSize;
        final length = math.min(chunkSize, meta.total - chunkStart);
        final from = math.max(start, chunkStart) - chunkStart;
        final to = math.min(end, chunkStart + length - 1) - chunkStart;
        if (!_onDisk(entry, i) && !entry.inflight.containsKey(i)) {
          _download(entry, meta, i, lastChunk, chunks);
        }
        final ahead = math.min(i + readAheadChunks, lastChunk);
        for (var c = i + 1; c <= ahead; c++) {
          if (entry.inflight.containsKey(c) || _onDisk(entry, c)) continue;
          _download(entry, meta, c, lastChunk, chunks);
          break;
        }
        var at = from;
        if (_onDisk(entry, i)) {
          at = await _sendFromDisk(entry, i, length, from, to, res, reader);
          if (at > to) continue;
        }
        final dl =
            entry.inflight[i] ?? _download(entry, meta, i, lastChunk, chunks);
        while (at <= to) {
          if (hungUp()) throw const _Cancelled();
          if (dl.error != null) throw dl.error!;
          final avail = math.min(dl.filled, to + 1);
          if (avail > at) {
            reader.wrote = true;
            res.add(dl.view(at, avail));
            servedBytes += avail - at;
            at = avail;
            await _flush(res);
          } else {
            await dl.changed().timeout(stallTimeout);
          }
        }
      }
      await res.close();
    } finally {
      entry.readers.remove(reader);
      _reap(entry);
    }
  }

  static Future<void> _flush(HttpResponse res) async {
    final flushed = res.flush();
    while (true) {
      try {
        await flushed.timeout(const Duration(milliseconds: 250));
        return;
      } on TimeoutException {
        if (res.connectionInfo == null) throw const _Cancelled();
      }
    }
  }

  bool _onDisk(_Entry e, int i) => _index.containsKey('${e.hash}/$i');
  File _file(String h, int i) => File('${directory.path}/$h/$i.chunk');
  File _metaFile(String h) => File('${directory.path}/$h/meta.json');

  Future<int> _sendFromDisk(
    _Entry entry,
    int index,
    int length,
    int from,
    int to,
    HttpResponse res,
    _Reader reader,
  ) async {
    final key = '${entry.hash}/$index';
    final chunk = _index[key];
    if (chunk == null) return from;
    chunk.pins++;
    RandomAccessFile? file;
    var at = from;
    try {
      try {
        file = await _file(entry.hash, index).open();
        if (await file.length() != length) {
          await file.close();
          file = null;
          await _drop(key);
          return from;
        }
      } on FileSystemException {
        await _drop(key);
        return from;
      }
      _touch(key, chunk);
      await file.setPosition(from);
      while (at <= to) {
        final List<int> piece;
        try {
          piece = await file.read(math.min(to - at + 1, 256 * 1024));
          if (piece.isEmpty) throw const FileSystemException('short chunk');
        } on FileSystemException {
          await _drop(key);
          return at;
        }
        if (res.connectionInfo == null) throw const _Cancelled();
        reader.wrote = true;
        res.add(piece);
        servedBytes += piece.length;
        at += piece.length;
        await _flush(res);
      }
      return at;
    } finally {
      chunk.pins--;
      await file?.close();
    }
  }

  void _touch(String key, _Chunk chunk) {
    _index
      ..remove(key)
      ..[key] = chunk;
    final now = DateTime.now();
    if (now.difference(chunk.touched) > const Duration(minutes: 5)) {
      chunk.touched = now;
      _ignore(_file(chunk.hash, chunk.index).setLastModified(now));
    }
  }

  Future<_Meta> _ensureMeta(_Entry e) => e.meta != null
      ? Future.value(e.meta!)
      : e.metaLoad ??= _loadMeta(e).whenComplete(() => e.metaLoad = null);

  Future<_Meta> _loadMeta(_Entry entry) async {
    if ((_perEntry[entry.hash] ?? 0) > 0) {
      try {
        final meta = _Meta.fromJson(
          jsonDecode(await _metaFile(entry.hash).readAsString()),
        );
        if (meta != null) return entry.meta = meta;
      } on Object {
        // Probe again.
      }
    }
    final session = _Session(entry, 0, 0, true);
    entry.sessions.add(session);
    unawaited(_run(session));
    await session.finished.future;
    return entry.meta!;
  }

  Future<void> _storeMeta(_Entry entry, _Meta meta) async {
    if (_suspended) return;
    final epoch = _epoch;
    try {
      await Directory('${directory.path}/${entry.hash}')
          .create(recursive: true);
      if (epoch != _epoch) return;
      await _metaFile(entry.hash).writeAsString(jsonEncode(meta.toJson()));
    } on Object {
      // Kept in memory.
    }
  }

  _Download _download(_Entry entry, _Meta meta, int index, int limit, int n) {
    var last = math.min(math.min(index + windowChunks - 1, limit), n - 1);
    for (var c = index + 1; c <= last; c++) {
      if (entry.inflight.containsKey(c) || _onDisk(entry, c)) {
        last = c - 1;
        break;
      }
    }
    final s = _Session(entry, index, last, false);
    for (var c = index; c <= last; c++) {
      final dl = _Download(c, math.min(chunkSize, meta.total - c * chunkSize));
      s.plan[c] = dl;
      entry.inflight[c] = dl;
    }
    entry.sessions.add(s);
    unawaited(_run(s));
    return s.plan[index]!;
  }

  void _reap(_Entry entry) {
    if (entry.meta == null) return;
    for (final s in List.of(entry.sessions)) {
      if (!entry.readers.any((r) => r.position <= s.last)) _cancel(s);
    }
  }

  void _cancel(_Session s) {
    if (s.cancelled) return;
    s.cancelled = true;
    unawaited(s._sub?.cancel());
    s._req?.abort();
    _settle(s, const _Cancelled());
  }

  void _settle(_Session s, Object? error) {
    final entry = s.entry;
    for (final dl in s.plan.values) {
      if (!dl.complete) {
        dl.fail(error ?? const FormatException('upstream body too short'));
        if (identical(entry.inflight[dl.index], dl)) {
          entry.inflight.remove(dl.index);
        }
      }
    }
    entry.sessions.remove(s);
    if (s.finished.isCompleted) return;
    if (s.probe && error != null) {
      s.finished.completeError(error);
    } else {
      s.finished.complete();
    }
  }

  HttpClient get _http => _client ??= clientFactory();

  Future<void> _run(_Session s) async {
    final epoch = _epoch;
    for (var attempt = 0; ; attempt++) {
      try {
        await _attempt(s, epoch);
        return;
      } on Object catch (error) {
        if (s.cancelled) return _settle(s, const _Cancelled());
        if (attempt >= maxRetries || !_transient(error)) {
          return _settle(s, error);
        }
        _trace('  upstream retry ${attempt + 1} after ${error.runtimeType}');
        final base = retryBackoff.inMilliseconds * (1 << attempt);
        await Future<void>.delayed(
          Duration(milliseconds: base + _jitter.nextInt(base ~/ 4 + 1)),
        );
        if (s.cancelled) return _settle(s, const _Cancelled());
      }
    }
  }

  static bool _transient(Object e) => switch (e) {
    _TransientUpstream() ||
    SocketException() ||
    HttpException() ||
    TimeoutException() => true,
    VideoCacheUpstreamError(:final status) =>
      status == 408 || status == 429 || (status >= 500 && status <= 504),
    _ => false,
  };

  Future<void> _attempt(_Session s, int epoch) async {
    final entry = s.entry;
    upstreamRequests++;
    final meta = entry.meta;
    final req = await _http.getUrl(entry.upstream).timeout(stallTimeout);
    s._req = req;
    if (s.cancelled) {
      req.abort();
      return;
    }
    req.headers
      ..set(HttpHeaders.acceptEncodingHeader, 'identity')
      ..set(HttpHeaders.userAgentHeader, userAgent);
    entry.headers.forEach(req.headers.set);
    if (meta == null) {
      req.headers.set(HttpHeaders.rangeHeader, 'bytes=0-${chunkSize - 1}');
    } else if (meta.ranges) {
      var from = s.first * chunkSize;
      for (final dl in s.plan.values) {
        if (!dl.complete) {
          from = dl.index * chunkSize + dl.filled;
          break;
        }
      }
      final to = math.min((s.last + 1) * chunkSize, meta.total) - 1;
      req.headers.set(HttpHeaders.rangeHeader, 'bytes=$from-$to');
    }
    _trace('  upstream GET ${req.headers.value(HttpHeaders.rangeHeader)}');
    final res = await req.close().timeout(stallTimeout);
    _trace('  upstream answered ${res.statusCode}');
    if (s.cancelled) {
      unawaited(res.listen((_) {}).cancel());
      return;
    }
    final status = res.statusCode;
    if (meta == null &&
        status == HttpStatus.requestedRangeNotSatisfiable &&
        s.probe) {
      final cr = res.headers.value(HttpHeaders.contentRangeHeader) ?? '';
      _ignore(res.drain<void>());
      if (_emptyRangeRe.hasMatch(cr)) {
        final known = _newMeta(res, 0, true);
        entry.meta = known;
        unawaited(_storeMeta(entry, known));
        return _settle(s, null);
      }
    }
    if (status != HttpStatus.ok && status != HttpStatus.partialContent) {
      _ignore(res.drain<void>());
      throw VideoCacheUpstreamError(status);
    }
    var offset = 0;
    var known = meta;
    if (status == HttpStatus.partialContent) {
      final m = _contentRangeRe.firstMatch(
        res.headers.value(HttpHeaders.contentRangeHeader) ?? '',
      );
      if (m == null) throw const FormatException('bad Content-Range');
      offset = int.parse(m.group(1)!);
      known ??= _newMeta(res, int.parse(m.group(3)!), true);
    } else {
      if (res.contentLength < 0) {
        throw meta == null
            ? const _Uncacheable()
            : const FormatException('unsized body');
      }
      known ??= _newMeta(res, res.contentLength, false);
    }
    final etag = res.headers.value(HttpHeaders.etagHeader);
    if (meta != null &&
        (meta.total != known.total ||
            (meta.etag != null && etag != null && meta.etag != etag))) {
      await _purge(entry);
      throw const FormatException('content changed');
    }
    if (meta == null) {
      entry.meta = known;
      unawaited(_storeMeta(entry, known));
      if (s.probe &&
          known.total > 0 &&
          !_onDisk(entry, 0) &&
          !entry.inflight.containsKey(0)) {
        final dl = _Download(0, math.min(chunkSize, known.total));
        s.plan[0] = dl;
        entry.inflight[0] = dl;
      }
    }
    if (s.plan.isEmpty) {
      unawaited(res.listen((_) {}).cancel());
      return _settle(s, null);
    }
    await _consume(s, res, offset, known, epoch);
    _settle(s, null);
  }

  _Meta _newMeta(HttpClientResponse res, int total, bool ranges) {
    final type = res.headers.contentType?.toString();
    return _Meta(
      total,
      type == null || type.isEmpty ? 'application/octet-stream' : type,
      res.headers.value(HttpHeaders.etagHeader),
      ranges,
    );
  }

  Future<void> _consume(
    _Session s,
    HttpClientResponse res,
    int offsetStart,
    _Meta meta,
    int epoch,
  ) {
    final entry = s.entry;
    final done = Completer<void>();
    var offset = offsetStart;
    var left = s.plan.values.where((d) => !d.complete).length;
    late final StreamSubscription<List<int>> sub;
    sub = res
        .timeout(stallTimeout)
        .listen(
          (data) {
            final bytes = data is Uint8List ? data : Uint8List.fromList(data);
            if (upstreamBytes == 0 || offset == offsetStart) {
              _trace('  upstream first bytes of session at $offset');
            }
            upstreamBytes += bytes.length;
            var at = 0;
            while (at < bytes.length) {
              final c = offset ~/ chunkSize;
              final chunkStart = c * chunkSize;
              final length = math.min(chunkSize, meta.total - chunkStart);
              if (length <= 0) break;
              final within = offset - chunkStart;
              final take = math.min(bytes.length - at, length - within);
              final dl = s.plan[c];
              if (dl != null && !dl.complete && dl.error == null) {
                dl.write(within, bytes, at, take);
                if (dl.complete) {
                  left--;
                  _commit(entry, dl, epoch);
                }
              }
              offset += take;
              at += take;
            }
            if (left <= 0 && !done.isCompleted) {
              unawaited(sub.cancel());
              done.complete();
            }
          },
          onError: (Object e) {
            if (!done.isCompleted) done.completeError(e);
          },
          onDone: () {
            if (done.isCompleted) return;
            if (left > 0) {
              done.completeError(
                const _TransientUpstream('upstream body too short'),
              );
            } else {
              done.complete();
            }
          },
          cancelOnError: true,
        );
    s._sub = sub;
    return done.future;
  }

  void _commit(_Entry entry, _Download dl, int epoch) {
    final write = _writeTail.then((_) => _writeChunk(entry, dl, epoch));
    _writeTail = write;
    _commits.add(write);
    unawaited(
      write.whenComplete(() {
        _commits.remove(write);
        if (identical(entry.inflight[dl.index], dl)) {
          entry.inflight.remove(dl.index);
        }
      }),
    );
  }

  Future<void> _writeChunk(_Entry entry, _Download dl, int epoch) async {
    if (_suspended) return;
    final key = '${entry.hash}/${dl.index}';
    final target = _file(entry.hash, dl.index);
    final tmp = File('${target.path}.tmp');
    try {
      final folder = Directory('${directory.path}/${entry.hash}');
      if (!await folder.exists()) await folder.create(recursive: true);
      final bytes = dl.view(0, dl.length);
      await (writeFile?.call(tmp, bytes) ??
          tmp.writeAsBytes(bytes, flush: false));
      if (epoch != _epoch) return await _delete(tmp, 0);
      _undeleted.remove(target.path);
      await tmp.rename(target.path);
    } on Object {
      await _delete(tmp, 0);
      if (++_writeFailures >= maxWriteFailures) _suspended = true;
      return;
    }
    _writeFailures = 0;
    final prev = _index.remove(key);
    if (prev != null) _bytes -= prev.size;
    _index[key] = _Chunk(entry.hash, dl.index, dl.length);
    _bytes += dl.length;
    _perEntry[entry.hash] =
        (_perEntry[entry.hash] ?? 0) + (prev == null ? 1 : 0);
    try {
      await _evict();
    } on Object {
      // Next chunk retries.
    }
    _notifySize();
  }

  Future<void> _purge(_Entry entry) async {
    _epoch++;
    entry.meta = null;
    for (final k
        in _index.keys.where((k) => k.startsWith('${entry.hash}/')).toList()) {
      await _drop(k);
    }
    await _delete(_metaFile(entry.hash), 0);
  }

  Future<void> _evict() async {
    for (final path in _undeleted.keys.toList()) {
      await _delete(File(path), _undeleted[path] ?? 0);
    }
    if (totalBytes <= maxBytes) return;
    for (final k in _index.keys.toList()) {
      if (totalBytes <= maxBytes) break;
      if (_index[k]!.pins > 0) continue;
      await _drop(k);
    }
  }

  Future<void> _drop(String key) async {
    final chunk = _index.remove(key);
    if (chunk == null) return;
    _bytes -= chunk.size;
    await _delete(_file(chunk.hash, chunk.index), chunk.size);
    final left = (_perEntry[chunk.hash] ?? 1) - 1;
    if (left <= 0) {
      _perEntry.remove(chunk.hash);
      try {
        await Directory('${directory.path}/${chunk.hash}')
            .delete(recursive: true);
      } on FileSystemException {
        // Still busy.
      }
    } else {
      _perEntry[chunk.hash] = left;
    }
    _notifySize();
  }

  Future<void> _delete(File file, int size) async {
    if (await _retryDelete(() => deleteFile?.call(file) ?? file.delete())) {
      _undeleted.remove(file.path);
    } else {
      _undeleted[file.path] = size;
    }
  }

  Future<void> _passThrough(_Entry entry, HttpRequest req) async {
    final res = req.response;
    final up = await _http.getUrl(entry.upstream);
    up.headers.set(HttpHeaders.userAgentHeader, userAgent);
    entry.headers.forEach(up.headers.set);
    final range = req.headers.value(HttpHeaders.rangeHeader);
    if (range != null) up.headers.set(HttpHeaders.rangeHeader, range);
    final ans = await up.close();
    res.statusCode = ans.statusCode;
    for (final h in const [
      HttpHeaders.contentTypeHeader,
      HttpHeaders.contentLengthHeader,
      HttpHeaders.contentRangeHeader,
      HttpHeaders.acceptRangesHeader,
    ]) {
      final v = ans.headers.value(h);
      if (v != null) res.headers.set(h, v);
    }
    if (req.method == 'HEAD') {
      await ans.drain<void>();
    } else {
      await res.addStream(ans);
    }
    await res.close();
  }
}
