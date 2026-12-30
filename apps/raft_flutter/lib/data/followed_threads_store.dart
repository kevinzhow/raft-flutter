import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';

import 'notification_levels.dart';

import 'package:raft_sync/raft_sync.dart' show canonicalWireSeq;

import 'device_preferences.dart' show FeatureFlagMemory;
import 'inbox_in_place_unread.dart'
    show peopleActivityRowsFlagKey, quietLineLeavesActivityRow;
import 'resource_row_reconcile.dart' show projectFullyRead;
import 'task_conversation_row.dart';
import 'workspace_entity_directory.dart' show WorkspaceEntityScope;

/// Source threadStore.followedThreads: the current principal's followed
/// threads for the selected server, shared by every mounted surface.
///
/// Lifecycle mirrors Web: loaded when the server is selected / the socket
/// connects (socketBridge reconnectSnapshot), patched in place by
/// `thread:updated`, reloaded when an update names a thread that is not in the
/// list (the server may auto-follow), and cleared only when the server-level
/// identity (principal, server, generation, role or capabilities) changes.
/// Refreshes keep the previous rows until the replacement is accepted.
///
/// Follow/unfollow are optimistic and revert on failure. An acknowledged write
/// is authoritative over an eventually consistent read issued as its echo
/// (follow refresh, `thread:followers-updated`); it yields to the server again
/// once a read agrees, on reconnect, or after a `thread:updated` for the thread.
class FollowedThreadsStore extends ChangeNotifier {
  FollowedThreadsStore({
    required WorkspaceEntityScope? Function() scope,
    required this.query,
    required this.command,
    this.authority,
    Stream<RaftEvent>? events,
    this.isOpen,
    this.readFrontier,
  }) : _readScope = scope {
    authority?.addListener(_authorityChanged);
    _subscription = events?.listen(_event);
  }

  static const path = '/channels/threads/followed';

  /// Rows per request (the server accepts 1 to 200) and the most requests one
  /// reload makes, so a runaway cursor cannot loop.
  static const pageSize = 200, maxPages = 100;

  /// The query of the page after [cursor] (the first page when null).
  static Map<String, dynamic> pageQuery(String? cursor) => {
    'limit': pageSize,
    'cursor': ?cursor,
  };

  /// Source FOLLOWED_THREADS_REFRESH_DELAY_MS: replies into threads that are
  /// not in the list (the server auto-followed them) share one reload.
  static const refreshDelay = Duration(milliseconds: 1500);

  final WorkspaceEntityScope? Function() _readScope;
  final Future<dynamic> Function(String path, {Map<String, dynamic>? query})
  query;
  final Future<dynamic> Function(String path, Map<String, dynamic> data)
  command;
  final Listenable? authority;
  final bool Function(String threadChannelId)? isOpen;

  /// The read this device already accepted for a thread (the read ledger's
  /// `maxReadSeq` and `readStateVersion`), or null when none is known.
  final ({BigInt maxReadSeq, int version})? Function(String threadChannelId)?
  readFrontier;
  StreamSubscription<RaftEvent>? _subscription;

  WorkspaceEntityScope? _scope;
  int _epoch = 0;
  bool _disposed = false;

  /// True once the owner asked for this store; reconnects and authority
  /// changes reload only a started store.
  bool started = false;
  List<Map<String, dynamic>> _rows = const [];
  Map<String, Map<String, dynamic>> _byParent = const {};
  final _overrides = <String, _FollowOverride>{};
  final _taskUnfollows = <String>{};

  /// Last prefsVersion applied per thread channel from `notification_prefs:updated`
  /// type `thread` frames (Web notificationSettingsStore ordering).
  final _threadPrefsVersions = <String, int>{};
  final _inFlight = <String>{};
  bool _loaded = false, _settled = false, _again = false, _connected = false;
  Object? _error;
  Future<void>? _pending;
  Timer? _coalesced;

  /// Clears every row when the server-level identity changes.
  bool synchronize() {
    if (_disposed) return false;
    final next = _readScope();
    if (next == _scope) return false;
    _scope = next;
    ++_epoch;
    _rows = const [];
    _byParent = const {};
    _overrides.clear();
    _taskUnfollows.clear();
    _threadPrefsVersions.clear();
    _inFlight.clear();
    _pending = null;
    _coalesced?.cancel();
    _coalesced = null;
    _loaded = _settled = _again = _connected = false;
    _error = null;
    final epoch = _epoch;
    // Getters synchronize lazily; the reload for the new identity is scheduled
    // here so whichever caller observes the change first starts it.
    // ignore: raft_lints/avoid_unreviewed_idle_work -- One-shot deferral out of a build or notification; the callback does not schedule another microtask itself.
    scheduleMicrotask(() {
      if (_disposed || epoch != _epoch) return;
      notifyListeners();
      if (started && _scope != null && !_settled && _pending == null) {
        unawaited(refresh());
      }
    });
    return true;
  }

  void _authorityChanged() => synchronize();

  /// A successful list was accepted for the current identity.
  bool get loaded {
    synchronize();
    return _loaded;
  }

  /// The first read for this identity finished (accepted or failed).
  bool get settled {
    synchronize();
    return _settled;
  }

  Object? get error {
    synchronize();
    return _error;
  }

  bool isFollowing(String parentMessageId) {
    synchronize();
    final override = _overrides[parentMessageId];
    if (override != null) return override.following;
    return _byParent.containsKey(parentMessageId);
  }

  /// A follow/unfollow write for this parent has not been acknowledged yet.
  bool isPending(String parentMessageId) {
    synchronize();
    return _inFlight.contains(parentMessageId);
  }

  String? threadChannelIdFor(String parentMessageId) {
    synchronize();
    final known = _overrides[parentMessageId]?.threadChannelId;
    if (known != null) return known;
    final id = _byParent[parentMessageId]?['threadChannelId'];
    return id is String ? id : null;
  }

  /// Followed rows (Source FollowedThread), newest activity first.
  List<Map<String, dynamic>> get threads {
    synchronize();
    return List.unmodifiable([
      for (final row in _rows)
        if (_overrides[row['parentMessageId']]?.following != false)
          Map<String, dynamic>.unmodifiable(row),
    ]);
  }

  /// Starts the list once per identity. Later calls reuse it.
  void start() {
    started = true;
    synchronize();
    if (!_settled && _pending == null) unawaited(refresh());
  }

  /// Fallback for a surface opened before the owner started the store.
  void ensure() {
    synchronize();
    if (_scope != null && !_settled && _pending == null) start();
  }

  /// Completes when the in-flight read (if any) settles.
  @visibleForTesting
  Future<void> get idle => _pending ?? Future.value();

  /// Stale-while-revalidate read. Concurrent callers share one request and
  /// schedule one trailing request.
  Future<void> refresh() {
    started = true;
    synchronize();
    final scope = _scope;
    if (_disposed || scope == null) return Future.value();
    final existing = _pending;
    if (existing != null) {
      _again = true;
      return existing;
    }
    // `_load` always suspends before its `finally`, so this is set first.
    return _pending = RaftClient.runRevalidating<Future<void>>(
      () => _load(scope, _epoch),
    );
  }

  Future<void> _load(WorkspaceEntityScope scope, int epoch) async {
    try {
      final rows = <Map<String, dynamic>>[];
      // Newest activity first, `pageSize` rows a request; a server before
      // `limit` returns the whole list at once and names no `next`.
      String? cursor;
      for (var page = 0; page < maxPages; page++) {
        final value = await Future.sync(
          () => query(path, query: pageQuery(cursor)),
        );
        if (!_accepts(scope, epoch)) return;
        final raw = value is Map ? value['threads'] : null;
        if (raw is! List) {
          throw const FormatException('Invalid followed threads response.');
        }
        for (final value in raw.whereType<Map>()) {
          final row = normalizeTaskConversationRow(
            Map<String, dynamic>.from(value),
          );
          if (row['conversationKind'] == 'task') {
            final id = row['threadChannelId'];
            if (id is String && id.isNotEmpty) rows.add(row);
          } else if (row['parentMessageId'] case final String parent
              when parent.isNotEmpty) {
            rows.add(row);
          }
        }
        final next = value['next'];
        if (next is! String || next.isEmpty || next == cursor) break;
        cursor = next;
      }
      if (_taskUnfollows.isNotEmpty) {
        final servedTasks = <String>{};
        rows.removeWhere((row) {
          if (row['conversationKind'] != 'task') return false;
          final id = row['threadChannelId'] as String;
          servedTasks.add(id);
          return _taskUnfollows.contains(id);
        });
        _taskUnfollows.retainAll(servedTasks);
      }
      _setRows(_projectKnownReads(rows, _rows));
      for (final entry in _overrides.entries.toList()) {
        if (!_inFlight.contains(entry.key) &&
            _byParent.containsKey(entry.key) == entry.value.following) {
          _overrides.remove(entry.key);
        }
      }
      _loaded = true;
      _error = null;
    } catch (error) {
      if (!_accepts(scope, epoch)) return;
      if (error is RaftApiException && [401, 403].contains(error.status)) {
        _setRows(const []);
        _loaded = false;
      }
      _error = error;
    } finally {
      if (_accepts(scope, epoch)) {
        _settled = true;
        _pending = null;
        notifyListeners();
        if (_again) {
          _again = false;
          unawaited(refresh());
        }
      }
    }
  }

  /// Source applyKnownReadStateProjectionsToFollowedThreads (v1.21.23): a
  /// served row with unread shows read when this device already holds that
  /// thread at 0 for the same latest activity ([previous] is the row list
  /// being replaced), or when the ledger's read is newer than the served row's
  /// `readStateVersion` (default 0) and covers the row's latest activity seq.
  /// Both clear through [projectFullyRead], so unread, jump target and mark go
  /// together; a read never raises unread and a row without a latest seq keeps
  /// the served state.
  List<Map<String, dynamic>> _projectKnownReads(
    List<Map<String, dynamic>> rows,
    List<Map<String, dynamic>> previous,
  ) {
    final frontier = readFrontier;
    final before = {for (final row in previous) row['threadChannelId']: row};
    return [for (final row in rows) _projectKnownRead(row, before, frontier)];
  }

  Map<String, dynamic> _projectKnownRead(
    Map<String, dynamic> row,
    Map<Object?, Map<String, dynamic>> before,
    ({BigInt maxReadSeq, int version})? Function(String)? frontier,
  ) {
    final id = row['threadChannelId'];
    final latest = canonicalWireSeq(row['latestActivitySeq']);
    if (id is! String || latest == null) return row;
    final served = row['readStateVersion'];
    final servedVersion = served is int ? served : 0;
    final local = before[id];
    final localVersion = local?['readStateVersion'] is int
        ? local!['readStateVersion'] as int
        : 0;
    if (local != null &&
        local['unreadCount'] == 0 &&
        canonicalWireSeq(local['latestActivitySeq']) == latest &&
        servedVersion <= localVersion) {
      return projectFullyRead(row, latest);
    }
    final ledger = frontier?.call(id);
    if (ledger == null || ledger.version <= servedVersion) {
      return row;
    }
    return projectFullyRead(row, ledger.maxReadSeq);
  }

  Future<void> follow(String parentMessageId) =>
      _mutate(parentMessageId, following: true);

  Future<void> unfollow(String parentMessageId, {String? threadChannelId}) =>
      _mutate(
        parentMessageId,
        following: false,
        threadChannelId: threadChannelId,
      );

  Future<void> _mutate(
    String parentMessageId, {
    required bool following,
    String? threadChannelId,
  }) async {
    synchronize();
    if (parentMessageId.isEmpty) throw ArgumentError.value(parentMessageId);
    final scope = _scope;
    if (_disposed || scope == null) {
      throw StateError('Followed threads are not available.');
    }
    if (_inFlight.contains(parentMessageId)) return;
    final threadId = threadChannelId ?? threadChannelIdFor(parentMessageId);
    if (!following && threadId == null) {
      throw StateError('The thread is not known yet.');
    }
    final epoch = _epoch;
    final previous = _overrides[parentMessageId];
    _overrides[parentMessageId] = _FollowOverride(following, threadId);
    _inFlight.add(parentMessageId);
    notifyListeners();
    try {
      final value = await command(
        following ? '/channels/threads/follow' : '/channels/threads/unfollow',
        following
            ? {'parentMessageId': parentMessageId}
            : {'threadChannelId': threadId},
      );
      if (!_accepts(scope, epoch)) return;
      final acknowledged = value is Map && value['threadChannelId'] is String
          ? value['threadChannelId'] as String
          : threadId;
      _acknowledge(parentMessageId, acknowledged, following);
    } catch (_) {
      if (_accepts(scope, epoch)) {
        if (previous == null) {
          _overrides.remove(parentMessageId);
        } else {
          _overrides[parentMessageId] = previous;
        }
      }
      rethrow;
    } finally {
      if (_accepts(scope, epoch)) {
        _inFlight.remove(parentMessageId);
        notifyListeners();
      }
    }
    // Source followThread refreshes the list for the full row; best effort.
    if (following && _accepts(scope, epoch)) unawaited(refresh());
  }

  /// A follow/unfollow committed by another surface (Activity).
  void acknowledge({
    required String parentMessageId,
    String? threadChannelId,
    required bool following,
  }) {
    synchronize();
    if (_disposed || _scope == null || parentMessageId.isEmpty) return;
    _acknowledge(parentMessageId, threadChannelId, following);
    notifyListeners();
  }

  void acknowledgeTask(String threadChannelId, {required bool following}) {
    synchronize();
    if (_disposed || _scope == null || threadChannelId.isEmpty) return;
    if (following) {
      _taskUnfollows.remove(threadChannelId);
      unawaited(refresh());
    } else {
      _taskUnfollows.add(threadChannelId);
      _setRows([
        for (final row in _rows)
          if (row['threadChannelId'] != threadChannelId) row,
      ]);
      notifyListeners();
    }
  }

  void _acknowledge(String parentMessageId, String? threadId, bool following) {
    final alreadyMatches = _byParent.containsKey(parentMessageId) == following;
    if (!following && _byParent.containsKey(parentMessageId)) {
      _setRows([
        for (final row in _rows)
          if (row['parentMessageId'] != parentMessageId) row,
      ]);
    }
    if (alreadyMatches) {
      _overrides.remove(parentMessageId);
    } else {
      _overrides[parentMessageId] = _FollowOverride(following, threadId);
    }
  }

  void _setRows(List<Map<String, dynamic>> rows) {
    _rows = rows;
    _byParent = {
      for (final row in rows)
        if (row['parentMessageId'] case final String parent
            when parent.isNotEmpty)
          parent: row,
    };
  }

  void _retireAcknowledged([String? parentMessageId]) {
    _overrides.removeWhere(
      (id, _) =>
          !_inFlight.contains(id) &&
          (parentMessageId == null || id == parentMessageId),
    );
  }

  bool _accepts(WorkspaceEntityScope scope, int epoch) =>
      !_disposed && epoch == _epoch && scope == _scope && scope == _readScope();

  void _event(RaftEvent event) {
    synchronize();
    if (_disposed || _scope == null || !started) return;
    if (event.name == 'connected') {
      // The first connect of an identity reuses the selection-time read.
      final first = !_connected;
      _connected = true;
      if (first && (_pending != null || _loaded)) return;
      _retireAcknowledged();
      _taskUnfollows.clear();
      unawaited(refresh());
      return;
    }
    final payload = event.payload;
    if (payload is! Map) return;
    if (event.name == 'notification_prefs:updated') {
      // A thread's level is its follow state (Web socketBridge
      // notificationPrefsUpdated -> loadFollowedThreads): reload the list
      // when the frame is for this server and is newer than what we held.
      final serverId = payload['serverId'], scopeId = payload['scopeId'];
      if (payload['type'] != 'thread' ||
          serverId != _scope!.serverId ||
          scopeId is! String ||
          scopeId.isEmpty ||
          !isLevelSetting(payload['level'])) {
        return;
      }
      final rawVersion = payload['prefsVersion'];
      final version = rawVersion is int && rawVersion >= 0 ? rawVersion : null;
      final key = 'thread:$scopeId';
      final held = _threadPrefsVersions[key];
      if (version != null && held != null && version <= held) return;
      if (version != null) _threadPrefsVersions[key] = version;
      unawaited(refresh());
      return;
    }
    if (event.name == 'message:new') {
      final context = payload['conversationContext'];
      final serverId = payload['serverId'];
      final channelId = payload['channelId'];
      if (context is Map &&
          context['channelType'] == 'task' &&
          payload['messageType'] != 'system' &&
          (serverId == null || serverId == _scope!.serverId) &&
          payload['id'] is String &&
          channelId is String &&
          channelId.isNotEmpty) {
        _requestRefresh();
      }
      return;
    }
    if (event.name != 'thread:updated') return;
    final threadId = payload['threadChannelId'];
    if (threadId is! String) return;
    final index = _rows.indexWhere((row) => row['threadChannelId'] == threadId);
    if (index < 0) {
      final parent = payload['parentMessageId'];
      if (parent is String) _retireAcknowledged(parent);
      _requestRefresh();
      return;
    }
    final row = _rows[index];
    final open = isOpen?.call(threadId) == true;
    final unread = payload['unreadCount'];
    final reply = payload['latestReply'];
    // Web liveReplyUnread: shown on screen is read, the member's own reply
    // (sent from another device or window) leaves the count, anything else
    // is one more. Only a reply that counts lights the @ mark or names the
    // first unread message.
    final counts = !open && !_isOwnReply(reply);
    // A line quiet for people is not activity on this person's row: it leaves
    // the row's time, so the list does not re-sort it over a thread with real
    // replies (Web `quietLineLeavesRow`, applied to the followed row only).
    // The frame's reply count and unread still land.
    final scope = _scope!;
    final quiet =
        reply is Map &&
        quietLineLeavesActivityRow(
          reply,
          scope.principal,
          fullRule:
              FeatureFlagMemory.read([
                scope.origin,
                scope.principal,
                scope.serverId,
                scope.role,
              ], peopleActivityRowsFlagKey) ??
              false,
        );
    final next = <String, dynamic>{
      ...row,
      if (payload['replyCount'] is num) 'replyCount': payload['replyCount'],
      if (!quiet && payload.containsKey('lastReplyAt'))
        'lastReplyAt': payload['lastReplyAt'],
      if (!open)
        'unreadCount': unread is num
            ? unread
            : ((row['unreadCount'] as num?) ?? 0) + (counts ? 1 : 0),
      // Source thread:updated: a reply that mentions the member lights the
      // thread's @ mark, and a reply into a fully read thread is its first
      // unread one.
      if (counts && _mentionsMember(reply)) 'hasMention': true,
      if (counts &&
          reply is Map &&
          reply['id'] is String &&
          ((row['unreadCount'] as num?) ?? 0) == 0)
        'firstUnreadMessageId': reply['id'],
    };
    final rows = [..._rows]..[index] = next;
    final keyed =
        [
          for (var i = 0; i < rows.length; i++)
            (rows[i], DateTime.tryParse('${rows[i]['lastReplyAt']}'), i),
        ]..sort((a, b) {
          final x = a.$2, y = b.$2;
          final c = x == null || y == null
              ? (x == null ? 1 : 0) - (y == null ? 1 : 0)
              : y.compareTo(x);
          return c != 0 ? c : a.$3.compareTo(b.$3);
        });
    _setRows([for (final item in keyed) item.$1]);
    notifyListeners();
  }

  bool _isOwnReply(dynamic reply) {
    final me = _scope?.principal;
    return me != null &&
        reply is Map &&
        reply['senderType'] == 'user' &&
        reply['senderId'] == me;
  }

  bool _mentionsMember(dynamic reply) {
    final me = _scope?.principal,
        list = reply is Map ? reply['mentions'] : null;
    return me != null &&
        list is List &&
        list.any((m) => m is Map && m['type'] == 'user' && m['id'] == me);
  }

  void _requestRefresh() {
    if (_coalesced?.isActive == true) return;
    // ignore: raft_lints/avoid_unreviewed_idle_work -- One-shot 1.5 s coalescing of followed-thread reloads (Web parity); cancelled by dispose and identity changes.
    _coalesced = Timer(refreshDelay, () {
      _coalesced = null;
      if (!_disposed && started) unawaited(refresh());
    });
  }

  /// Source applyServerThreadUnread, for an accepted `read_state:updated`
  /// scope [fact] that carries the unread count left after the read. A read
  /// only lowers unread, never raises it, and a zero that describes an older
  /// frontier cannot erase a reply this device already knows about.
  void applyReadStateHint(Map fact) {
    synchronize();
    final scope = fact['scopeId'], left = fact['unreadCount'];
    if (_disposed || scope is! String || left is! int || left < 0) return;
    final index = _rows.indexWhere((row) => row['threadChannelId'] == scope);
    if (index < 0) return;
    final row = _rows[index], current = row['unreadCount'];
    if (current is! num || current <= left) return;
    final latest = canonicalWireSeq(row['latestActivitySeq']);
    final read = canonicalWireSeq(fact['maxReadSeq']);
    if (left == 0 && latest != null && read != null && latest > read) return;
    final rows = [..._rows]
      ..[index] = {
        ...row,
        'unreadCount': left,
        if (fact['readStateVersion'] is int &&
            (row['readStateVersion'] is! int ||
                (fact['readStateVersion'] as int) >
                    (row['readStateVersion'] as int)))
          'readStateVersion': fact['readStateVersion'],
        // A count, not a position: keep the jump target while anything is
        // unread, drop it once nothing is.
        if (left == 0) 'firstUnreadMessageId': null,
      };
    _setRows(rows);
    notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _coalesced?.cancel();
    ++_epoch;
    authority?.removeListener(_authorityChanged);
    _subscription?.cancel();
    _rows = const [];
    _byParent = const {};
    _overrides.clear();
    _taskUnfollows.clear();
    _inFlight.clear();
    _pending = null;
    super.dispose();
  }
}

class _FollowOverride {
  const _FollowOverride(this.following, this.threadChannelId);
  final bool following;
  final String? threadChannelId;
}
