import 'dart:async';
import 'dart:ui' show Image, VoidCallback;

import 'package:flutter/foundation.dart' show ValueNotifier;

import 'attachment_player.dart';
import 'bounded_lru.dart';
import 'memory_budgets.dart';
import 'memory_release.dart';
import 'video_frame_probe.dart' show VideoShape;

class PlayerSessions {
  PlayerSessions({
    this.maxLive = RaftMemoryBudgets.playerLive,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final int maxLive;
  final DateTime Function() _now;
  final Map<String, PlayerSession> _sessions = {};
  Object? _scope;

  final Map<String, bool> hdrVerdicts = BoundedLruMap(maxRemembered);

  final Set<String> prepared = BoundedLruSet(maxRemembered);

  final Map<String, Duration> resumeAt = BoundedLruMap(maxRemembered);

  final Map<String, VideoShape> shapes = BoundedLruMap(maxRemembered);

  final ValueNotifier<int> shapeChanges = ValueNotifier<int>(0);

  void rememberShape(String key, VideoShape shape) {
    if (_disposed || shapes[key] == shape) return;
    shapes[key] = shape;
    shapeChanges.value++;
  }

  final Set<String> frameFailed = BoundedLruSet(maxRemembered);

  static const maxRemembered = RaftMemoryBudgets.playerRememberedEntries;
  static const maxStills = RaftMemoryBudgets.playerStillEntries;
  static const maxStillBytes = RaftMemoryBudgets.playerStillBytes;
  final Map<String, Image> _stills = {};

  int get stillCount => _stills.length;
  int get stillBytes => _stills.values.fold(0, (n, i) => n + _bytesOf(i));
  static int _bytesOf(Image image) => image.width * image.height * 4;

  int trimStills() {
    var released = 0;
    for (final key in _stills.keys.toList()) {
      final session = _sessions[key];
      if (session != null &&
          !session.closed &&
          (session.viewers > 0 || session.player.playback.playing)) {
        continue;
      }
      _stills.remove(key)?.dispose();
      released++;
    }
    return released;
  }

  VoidCallback installMemoryTrim([RaftMemoryRelease? release]) {
    final memory = release ?? RaftMemoryRelease.instance;
    final removeTrimmer = memory.addTrimmer((_) => trimStills());
    final removeReporter = memory.addReporter(
      'playerSessions',
      () =>
          '$length live $stillCount/$maxStills stills '
          '$stillBytes/$maxStillBytes B hdr ${hdrVerdicts.length} '
          'prepared ${prepared.length} resume ${resumeAt.length} '
          '(each <= $maxRemembered)',
    );
    return () {
      removeTrimmer();
      removeReporter();
    };
  }

  void forgetFrames() {
    if (shapes.isNotEmpty && !_disposed) shapeChanges.value++;
    shapes.clear();
    frameFailed.clear();
  }

  bool hasStill(String key) => _stills.containsKey(key);

  Image? stillFor(String key) => _stills[key]?.clone();

  void keepStill(String key, Image image) {
    _stills.remove(key)?.dispose();
    _stills[key] = image.clone();
    var bytes = stillBytes;
    while (_stills.length > maxStills ||
        (bytes > maxStillBytes && _stills.length > 1)) {
      final oldest = _stills.keys.first;
      final dropped = _stills.remove(oldest)!;
      bytes -= _bytesOf(dropped);
      dropped.dispose();
    }
  }

  bool isLive(String key) {
    final session = _sessions[key];
    return session != null && !session.failed && !session.closed;
  }

  int created = 0;
  int get length => _sessions.length;

  PlayerHold acquire(
    String key, {
    Object? scope,
    String? channelId,
    bool viewer = false,
    required AttachmentPlayer Function() create,
    required Future<AttachmentSource> Function() source,
  }) {
    synchronize(scope);
    var session = _sessions[key];
    if (session != null && session.failed) {
      _sessions.remove(key);
      session._orphan();
      session = null;
    }
    if (session == null) {
      created++;
      session = PlayerSession._(this, key, channelId, create());
      _sessions[key] = session;
      session._start(source);
      _enforceCap(session);
    }
    session.lastUsed = _now();
    return PlayerHold._(session, viewer: viewer);
  }

  void _enforceCap(PlayerSession keep) {
    while (_sessions.length > maxLive) {
      final candidates = [
        for (final s in _sessions.values)
          if (!identical(s, keep) &&
              s.viewers == 0 &&
              !s.player.playback.playing)
            s,
      ]..sort((a, b) => a.lastUsed.compareTo(b.lastUsed));
      if (candidates.isEmpty) return;
      candidates.first._evict();
    }
  }

  void _gone(PlayerSession session) {
    if (identical(_sessions[session.key], session)) {
      _sessions.remove(session.key);
    }
  }

  void invalidateChannel(String channelId) {
    for (final session in _sessions.values.toList()) {
      if (session.channelId == channelId) session._drop();
    }
  }

  void synchronize(Object? scope) {
    if (scope == _scope) return;
    _scope = scope;
    clear();
  }

  void clear() {
    hdrVerdicts.clear();
    prepared.clear();
    resumeAt.clear();
    shapes.clear();
    frameFailed.clear();
    for (final image in _stills.values) {
      image.dispose();
    }
    _stills.clear();
    for (final session in _sessions.values.toList()) {
      session._drop();
    }
  }

  bool _disposed = false;

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    clear();
    shapeChanges.dispose();
  }
}

class PlayerSession {
  PlayerSession._(this._owner, this.key, this.channelId, this.player);
  final PlayerSessions _owner;
  final String key;
  final String? channelId;
  final AttachmentPlayer player;
  int holders = 0, viewers = 0;
  bool failed = false, closed = false, opened = false;
  DateTime lastUsed = DateTime.fromMillisecondsSinceEpoch(0);
  final List<PlayerHold> _holds = [];
  Future<void>? _opening;

  bool get viewerOpen => viewers > 0;

  void _start(Future<AttachmentSource> Function() source) {
    final opening = () async {
      final resolved = await source();
      if (closed) return;
      await player.open(resolved);
      opened = true;
    }();
    _opening = opening.catchError((Object error) {
      failed = true;
      throw error;
    });
    unawaited(_opening!.catchError((_) {}));
  }

  void _orphan() {
    if (closed) return;
    closed = true;
    unawaited(() async {
      try {
        await player.dispose();
      } on Object {
        // A failing native player must not keep anything.
      }
    }());
  }

  void _drop() {
    _owner._gone(this);
    _orphan();
  }

  void _evict() {
    final holds = _holds.toList();
    _drop();
    for (final hold in holds) {
      hold.onEvicted?.call();
    }
  }

  void _release(PlayerHold hold, bool viewer) {
    _holds.remove(hold);
    if (holders > 0) holders--;
    if (viewer && viewers > 0) viewers--;
    if (holders == 0) _drop();
  }
}

class PlayerHold {
  PlayerHold._(this.session, {required this.viewer}) {
    session.holders++;
    session._holds.add(this);
    if (viewer) session.viewers++;
  }
  final PlayerSession session;
  final bool viewer;
  bool _released = false;

  AttachmentPlayer get player => session.player;

  Future<void> get ready => session._opening!;

  bool get orphaned => session.closed;

  VoidCallback? onEvicted;

  void touch() => session.lastUsed = DateTime.now();

  void release() {
    if (_released) return;
    _released = true;
    session._release(this, viewer);
  }
}
