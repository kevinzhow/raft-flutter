import 'dart:async';
import 'dart:math';

enum SyncListSnapshot {
  channels('channels'),
  channelMembers('channel_members'),
  serverMembers('server_members'),
  agents('agents'),
  inbox('inbox'),
  unread('unread'),
  followedThreads('followed_threads'),
  machines('machines'),
  sidebarOrder('sidebar_order'),
  serverOrder('server_order');

  const SyncListSnapshot(this.wire);
  final String wire;

  static SyncListSnapshot? fromWire(Object? name) {
    for (final value in values) {
      if (value.wire == name) return value;
    }
    return null;
  }
}

abstract final class SyncFetchReason {
  static const reconnect = 'reconnect';
  static const syncReset = 'sync_reset';
  static const legacyNoFields = 'legacy_no_fields';
  static const unpatchable = 'sync_unpatchable';
}

const _rowEntitySnapshot = {
  'channel': SyncListSnapshot.channels,
  'channel_member': SyncListSnapshot.channelMembers,
  'server_member': SyncListSnapshot.serverMembers,
  'agent': SyncListSnapshot.agents,
  'machine': SyncListSnapshot.machines,
  'sidebar_order': SyncListSnapshot.sidebarOrder,
  'server_order': SyncListSnapshot.serverOrder,
};

const conversationSnapshots = [
  SyncListSnapshot.inbox,
  SyncListSnapshot.unread,
  SyncListSnapshot.followedThreads,
];

class SyncConversationState {
  const SyncConversationState({this.read, this.done, this.follow});

  final ({int readSeq, int readStateVersion, bool markedUnread})? read;
  final ({bool done, String? doneFrontierSeq})? done;
  final ({bool followed, bool threadDone})? follow;

  SyncConversationState merge(SyncConversationState later) =>
      SyncConversationState(
        read: later.read ?? read,
        done: later.done ?? done,
        follow: later.follow ?? follow,
      );
}

bool _count(Object? value) => value is int && value >= 0;

SyncConversationState? readSyncConversationState(Map change) {
  ({int readSeq, int readStateVersion, bool markedUnread})? read;
  ({bool done, String? doneFrontierSeq})? done;
  ({bool followed, bool threadDone})? follow;
  if (change.containsKey('read')) {
    final value = change['read'];
    if (value is! Map ||
        !_count(value['readSeq']) ||
        !_count(value['readStateVersion'])) {
      return null;
    }
    read = (
      readSeq: value['readSeq'] as int,
      readStateVersion: value['readStateVersion'] as int,
      markedUnread: value['markedUnread'] == true,
    );
  }
  if (change.containsKey('done')) {
    final value = change['done'];
    if (value is! Map || value['done'] is! bool) return null;
    final frontier = value['doneFrontierSeq'];
    if (frontier != null &&
        (frontier is! String || !RegExp(r'^[0-9]+$').hasMatch(frontier))) {
      return null;
    }
    done = (done: value['done'] as bool, doneFrontierSeq: frontier as String?);
  }
  if (change.containsKey('follow')) {
    final value = change['follow'];
    if (value is! Map ||
        value['followed'] is! bool ||
        value['threadDone'] is! bool) {
      return null;
    }
    follow = (
      followed: value['followed'] as bool,
      threadDone: value['threadDone'] as bool,
    );
  }
  if (read == null && done == null && follow == null) return null;
  return SyncConversationState(read: read, done: done, follow: follow);
}

const syncChannelRowRefreshLimit = 20;

const syncMaxPages = 20;

const syncPullFailuresToDrop = 2;

const syncPullRetryMin = Duration(seconds: 30);
const syncPullRetrySpread = Duration(seconds: 30);

const syncChangesTimeout = Duration(seconds: 5);

class SyncChangesPlan {
  final snapshots = <SyncListSnapshot>{};

  final channelIds = <String>{};

  final memberChannelIds = <String>{};

  final conversations = <String, SyncConversationState>{};
  final reasons = <SyncListSnapshot, String>{};

  final channelScopes = <String, String>{};

  final messages = <String, Map<String, dynamic>>{};

  void addAll() {
    snapshots.addAll(SyncListSnapshot.values);
  }

  void addNames(Object? names) {
    if (names is! List) return;
    for (final name in names) {
      final known = SyncListSnapshot.fromWire(name);
      if (known == null) {
        addAll();
      } else {
        snapshots.add(known);
      }
    }
  }
}

SyncChangesPlan planSyncChanges(List changes, [SyncChangesPlan? into]) {
  final plan = into ?? SyncChangesPlan();
  for (final raw in changes) {
    if (raw is! Map) continue;
    final entity = raw['entity'], op = raw['op'], id = raw['id'];
    if (id is! String) continue;
    if (entity == 'conversation') {
      final state = op == 'stale' ? readSyncConversationState(raw) : null;
      if (state != null) {
        final previous = plan.conversations.remove(id);
        plan.conversations[id] = previous?.merge(state) ?? state;
        continue;
      }
      for (final name in conversationSnapshots) {
        plan.snapshots.add(name);
        plan.reasons[name] = SyncFetchReason.legacyNoFields;
      }
      continue;
    }
    if (entity == 'scope') {
      plan.addNames(raw['snapshots']);
      if (raw['scopeKind'] == 'channel' && (op == 'added' || op == 'removed')) {
        plan.channelScopes.remove(id);
        plan.channelScopes[id] = op as String;
      }
      if (op != 'added') {
        if (raw['scopeKind'] == 'server') {
          plan.snapshots.add(SyncListSnapshot.serverOrder);
        } else {
          plan.snapshots.addAll(const [
            SyncListSnapshot.channels,
            SyncListSnapshot.inbox,
            SyncListSnapshot.unread,
          ]);
        }
      }
      continue;
    }
    if (entity == 'message') {
      final row = op == 'upsert' ? raw['row'] : null;
      if (row is Map && row['id'] == id && row['channelId'] is String) {
        plan.messages.remove(id);
        plan.messages[id] = Map<String, dynamic>.from(row);
      }
      continue;
    }
    final snapshot = _rowEntitySnapshot[entity];
    if (snapshot == null) continue;
    if (op != 'upsert' && op != 'delete') {
      plan.snapshots.add(snapshot);
      continue;
    }
    if (entity == 'channel') {
      if (op == 'upsert') {
        plan.channelIds.add(id);
      } else {
        plan.snapshots.add(SyncListSnapshot.channels);
      }
      continue;
    }
    if (entity == 'channel_member') {
      final channelId = id.split(':').first;
      if (channelId.isNotEmpty) {
        plan.memberChannelIds.add(channelId);
        plan.channelIds.add(channelId);
      }
      continue;
    }
    plan.snapshots.add(snapshot);
  }
  if (plan.channelIds.length > syncChannelRowRefreshLimit) {
    plan.snapshots.add(SyncListSnapshot.channels);
    plan.channelIds.clear();
  }
  return plan;
}

class SyncSnapshotLoader {
  const SyncSnapshotLoader({required this.load, this.settleInFlight});
  final FutureOr<void> Function(String? reason) load;
  final Future<void> Function()? settleInFlight;
}

typedef SyncChangesFetch = Future<Object?> Function(String? since);

enum SyncPullResult { applied, kept, dropped }

class _SnapshotRunner {
  _SnapshotRunner(this.loaders, this.disposed);
  final Map<SyncListSnapshot, SyncSnapshotLoader> loaders;
  final bool Function() disposed;
  final _running = <SyncListSnapshot, Future<void>>{};
  final _dirty = <SyncListSnapshot>{};
  final _reasons = <SyncListSnapshot, String?>{};

  Future<void> request(SyncListSnapshot name, [String? reason]) {
    _reasons[name] = reason;
    final current = _running[name];
    if (current != null) {
      _dirty.add(name);
      return current;
    }
    final run = () async {
      try {
        do {
          _dirty.remove(name);
          final loader = loaders[name];
          if (loader == null || disposed()) break;
          try {
            await loader.settleInFlight?.call();
            if (disposed()) break;
            await loader.load(_reasons[name]);
          } catch (_) {}
        } while (_dirty.contains(name));
      } finally {
        _running.remove(name);
      }
    }();
    _running[name] = run;
    return run;
  }
}

class SyncChangesSession {
  SyncChangesSession({
    required this.serverId,
    required this.fetch,
    required this.loaders,
    required this.refreshChannel,
    required this.notifyChannelMembers,
    required this.isTransient,
    this.applyConversation,
    this.applyMessage,
    this.deferReset,
    this.onCursorDropped,
    this.channelScopeChanged,
    Timer Function(Duration, void Function())? timer,
    Random? random,
  }) : _timer = timer ?? Timer.new,
       _random = random ?? Random() {
    _runner = _SnapshotRunner(loaders, () => _disposed);
  }

  final String serverId;
  final SyncChangesFetch fetch;
  final Map<SyncListSnapshot, SyncSnapshotLoader> loaders;
  final FutureOr<void> Function(String channelId) refreshChannel;
  final void Function(String channelId) notifyChannelMembers;

  final bool Function(Object error) isTransient;

  final bool Function(String channelId, SyncConversationState state)?
  applyConversation;

  final void Function(Map<String, dynamic> row)? applyMessage;

  final void Function(void Function() run, Set<SyncListSnapshot> snapshots)?
  deferReset;

  final void Function()? onCursorDropped;

  final void Function(String channelId, String op)? channelScopeChanged;

  final Timer Function(Duration, void Function()) _timer;
  final Random _random;
  late final _SnapshotRunner _runner;

  String? _cursor;
  int _failures = 0;
  Future<SyncPullResult>? _pulling;
  bool _pullAgain = false;
  Timer? _retry;
  bool _disposed = false;

  bool get hasCursor => _cursor != null;
  bool get disposed => _disposed;

  bool get retryPending => _retry != null;

  void dispose() {
    _disposed = true;
    _cancelRetry();
    _setCursor(null);
  }

  void _cancelRetry() {
    _retry?.cancel();
    _retry = null;
  }

  void _setCursor(String? cursor) {
    _cursor = cursor;
    _failures = 0;
  }

  void resnapshotAll(String reason, {Set<SyncListSnapshot> except = const {}}) {
    if (_disposed) return;
    for (final name in SyncListSnapshot.values) {
      if (!except.contains(name)) unawaited(_runner.request(name, reason));
    }
  }

  Future<bool> start() async {
    try {
      final response = await fetch(null);
      final cursor = response is Map ? response['cursor'] : null;
      if (_disposed || cursor is! String) return false;
      _setCursor(cursor);
      return true;
    } catch (_) {
      _setCursor(null);
      return false;
    }
  }

  Future<SyncPullResult> pull() {
    final pulling = _pulling;
    if (pulling != null) {
      _pullAgain = true;
      return pulling;
    }
    _cancelRetry();
    final run = () async {
      try {
        SyncPullResult result;
        do {
          _pullAgain = false;
          result = await _pullOnce();
        } while (result == SyncPullResult.applied && _pullAgain && !_disposed);
        if (_disposed) return result;
        if (result == SyncPullResult.dropped) onCursorDropped?.call();
        if (result == SyncPullResult.kept) {
          final delay =
              syncPullRetryMin + syncPullRetrySpread * _random.nextDouble();
          _retry = _timer(delay, () {
            _retry = null;
            unawaited(pull());
          });
        }
        return result;
      } finally {
        _pulling = null;
      }
    }();
    _pulling = run;
    return run;
  }

  Future<SyncPullResult> _pullOnce() async {
    var cursor = _cursor;
    if (cursor == null || _disposed) return SyncPullResult.dropped;
    final plan = SyncChangesPlan();
    var wasReset = false;
    try {
      var pages = 0;
      while (true) {
        final response = await fetch(cursor);
        if (_disposed) return SyncPullResult.dropped;
        final next = response is Map ? response['cursor'] : null;
        if (response is! Map || next is! String) {
          throw const FormatException('sync/changes: no cursor');
        }
        final reset = response['reset'];
        if (reset is Map) {
          plan.addNames(reset['snapshots']);
          for (final name in plan.snapshots) {
            plan.reasons[name] = SyncFetchReason.syncReset;
          }
          wasReset = true;
          plan.channelIds.clear();
          plan.memberChannelIds.clear();
          plan.conversations.clear();
          cursor = next;
          break;
        }
        final changes = response['changes'];
        planSyncChanges(changes is List ? changes : const [], plan);
        cursor = next;
        if (response['hasMore'] != true) break;
        pages += 1;
        if (pages >= syncMaxPages) {
          for (final name in SyncListSnapshot.values) {
            plan.snapshots.add(name);
            plan.reasons[name] = SyncFetchReason.syncReset;
          }
          break;
        }
      }
    } catch (error) {
      if (_disposed) return SyncPullResult.dropped;
      if (isTransient(error) && _failures + 1 < syncPullFailuresToDrop) {
        _failures += 1;
        return SyncPullResult.kept;
      }
      _setCursor(null);
      return SyncPullResult.dropped;
    }
    _setCursor(cursor);
    final defer = deferReset;
    if (wasReset && defer != null) {
      defer(() {
        if (!_disposed) _apply(plan);
      }, plan.snapshots);
    } else {
      _apply(plan);
    }
    return SyncPullResult.applied;
  }

  void _apply(SyncChangesPlan plan) {
    if (!conversationSnapshots.every(plan.snapshots.contains)) {
      for (final MapEntry(key: id, value: state)
          in plan.conversations.entries) {
        if (applyConversation?.call(id, state) ?? false) continue;
        for (final name in conversationSnapshots) {
          plan.snapshots.add(name);
          plan.reasons.putIfAbsent(name, () => SyncFetchReason.unpatchable);
        }
        break;
      }
    }
    for (final MapEntry(key: id, value: op) in plan.channelScopes.entries) {
      channelScopeChanged?.call(id, op);
    }
    for (final name in plan.snapshots) {
      unawaited(_runner.request(name, plan.reasons[name]));
    }
    for (final row in plan.messages.values) {
      applyMessage?.call(row);
    }
    if (!plan.snapshots.contains(SyncListSnapshot.channels)) {
      for (final id in plan.channelIds) {
        unawaited(Future.sync(() => refreshChannel(id)).catchError((_) {}));
      }
    }
    if (!plan.snapshots.contains(SyncListSnapshot.channelMembers)) {
      plan.memberChannelIds.forEach(notifyChannelMembers);
    }
  }
}
