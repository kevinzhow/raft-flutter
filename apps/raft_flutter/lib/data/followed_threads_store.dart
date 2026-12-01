import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_sync/raft_sync.dart' show canonicalWireSeq;

import 'resource_row_reconcile.dart' show projectFullyRead;
import 'task_conversation_row.dart';
import 'workspace_entity_directory.dart' show WorkspaceEntityScope;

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

  static const pageSize = 200, maxPages = 100;

  static Map<String, dynamic> pageQuery(String? cursor) => {
    'limit': pageSize,
    'cursor': ?cursor,
  };

  static const refreshDelay = Duration(milliseconds: 1500);

  final WorkspaceEntityScope? Function() _readScope;
  final Future<dynamic> Function(String path, {Map<String, dynamic>? query})
  query;
  final Future<dynamic> Function(String path, Map<String, dynamic> data)
  command;
  final Listenable? authority;
  final bool Function(String threadChannelId)? isOpen;

  final ({BigInt maxReadSeq, int version})? Function(String threadChannelId)?
  readFrontier;
  StreamSubscription<RaftEvent>? _subscription;

  WorkspaceEntityScope? _scope;
  int _epoch = 0;
  bool _disposed = false;

  bool started = false;
  List<Map<String, dynamic>> _rows = const [];
  Map<String, Map<String, dynamic>> _byParent = const {};
  final _overrides = <String, _FollowOverride>{};
  final _taskUnfollows = <String>{};
  final _inFlight = <String>{};
  bool _loaded = false, _settled = false, _again = false, _connected = false;
  Object? _error;
  Future<void>? _pending;
  Timer? _coalesced;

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
    _inFlight.clear();
    _pending = null;
    _coalesced?.cancel();
    _coalesced = null;
    _loaded = _settled = _again = _connected = false;
    _error = null;
    final epoch = _epoch;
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

  bool get loaded {
    synchronize();
    return _loaded;
  }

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

  List<Map<String, dynamic>> get threads {
    synchronize();
    return List.unmodifiable([
      for (final row in _rows)
        if (_overrides[row['parentMessageId']]?.following != false)
          Map<String, dynamic>.unmodifiable(row),
    ]);
  }

  void start() {
    started = true;
    synchronize();
    if (!_settled && _pending == null) unawaited(refresh());
  }

  void ensure() {
    synchronize();
    if (_scope != null && !_settled && _pending == null) start();
  }

  @visibleForTesting
  Future<void> get idle => _pending ?? Future.value();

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
    return _pending = _load(scope, _epoch);
  }

  Future<void> _load(WorkspaceEntityScope scope, int epoch) async {
    try {
      final rows = <Map<String, dynamic>>[];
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
    if (following && _accepts(scope, epoch)) unawaited(refresh());
  }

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
    final counts = !open && !_isOwnReply(reply);
    final next = <String, dynamic>{
      ...row,
      if (payload['replyCount'] is num) 'replyCount': payload['replyCount'],
      if (payload.containsKey('lastReplyAt'))
        'lastReplyAt': payload['lastReplyAt'],
      if (!open)
        'unreadCount': unread is num
            ? unread
            : ((row['unreadCount'] as num?) ?? 0) + (counts ? 1 : 0),
      if (counts && _mentionsMember(reply)) 'hasMention': true,
      if (counts &&
          reply is Map &&
          reply['id'] is String &&
          ((row['unreadCount'] as num?) ?? 0) == 0)
        'firstUnreadMessageId': reply['id'],
    };
    final rows = [..._rows]..[index] = next;
    final order = {for (var i = 0; i < rows.length; i++) rows[i]: i};
    rows.sort((a, b) {
      final x = DateTime.tryParse('${a['lastReplyAt']}');
      final y = DateTime.tryParse('${b['lastReplyAt']}');
      final c = x == null || y == null
          ? (x == null ? 1 : 0) - (y == null ? 1 : 0)
          : y.compareTo(x);
      return c != 0 ? c : order[a]!.compareTo(order[b]!);
    });
    _setRows(rows);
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
