import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_sync/raft_sync.dart' show AgentTypingEvent, LiveEvent;

const agentTypingTtl = Duration(seconds: 20);

const agentTypingClearedCallsMax = 128;

@immutable
class AgentTypingEntry {
  const AgentTypingEntry({
    required this.agentId,
    required this.callId,
    required this.channelId,
    required this.parentMessageId,
    required this.startedAt,
    required this.deadline,
  });
  final String agentId, callId, channelId;
  final String? parentMessageId;

  final int startedAt, deadline;
}

int localTypingDeadline(int expiresAt, int now) {
  final remaining = expiresAt - now;
  final ttl = agentTypingTtl.inMilliseconds;
  return now + (remaining > 0 && remaining <= ttl ? remaining : ttl);
}

class AgentTypingStore implements Listenable {
  AgentTypingStore({
    required this.events,
    required this.serverId,
    int Function()? now,
  }) : _now = now ?? (() => DateTime.now().millisecondsSinceEpoch);

  final Stream<RaftEvent> events;

  final String? Function() serverId;
  final int Function() _now;

  static final _stores = Expando<AgentTypingStore>('agent typing');

  static AgentTypingStore of(RaftClient client) => _stores[client] ??=
      AgentTypingStore(events: client.events, serverId: () => client.serverId);

  final _byChannel = <String, List<AgentTypingEntry>>{};
  final _clearedCalls = <String, int>{};
  StreamSubscription<RaftEvent>? _subscription;
  Timer? _expiry;
  String? _server;
  final _listeners = <VoidCallback>[];

  @override
  void addListener(VoidCallback listener) {
    _listeners.add(listener);
    if (_listeners.length == 1) {
      _subscription = events.listen(receive);
    }
  }

  @override
  void removeListener(VoidCallback listener) {
    if (!_listeners.remove(listener)) return;
    if (_listeners.isEmpty) {
      unawaited(_subscription?.cancel());
      _subscription = null;
      _reset();
    }
  }

  void _reset() {
    _expiry?.cancel();
    _expiry = null;
    _byChannel.clear();
    _clearedCalls.clear();
  }

  void receive(RaftEvent event) {
    switch (event.name) {
      case AgentTypingEvent.name:
        if (LiveEvent.read(event.name, event.payload)
            case final AgentTypingEvent typing
            when typing.serverId == serverId()) {
          apply(typing);
        }
      case 'message:new':
        final message = event.payload;
        if (message is Map) clearForMessage(message);
      case 'connected':
        clear();
    }
  }

  void _commit() {
    _scheduleExpiry();
    for (final listener in List.of(_listeners)) {
      listener();
    }
  }

  void _checkServer() {
    final server = serverId();
    if (server == _server) return;
    _server = server;
    _reset();
  }

  static String _key(String agentId, String callId) => '$agentId\u0000$callId';

  void _rememberCleared(Iterable<AgentTypingEntry> entries, int now) {
    for (final entry in entries) {
      final key = _key(entry.agentId, entry.callId);
      _clearedCalls.remove(key);
      _clearedCalls[key] = now + agentTypingTtl.inMilliseconds;
    }
    while (_clearedCalls.isNotEmpty &&
        (_clearedCalls.length > agentTypingClearedCallsMax ||
            _clearedCalls.values.first <= now)) {
      _clearedCalls.remove(_clearedCalls.keys.first);
    }
  }

  bool _isClearedCall(String agentId, String callId, int now) {
    final key = _key(agentId, callId);
    final until = _clearedCalls.remove(key);
    if (until == null || until <= now) return false;
    _clearedCalls[key] = now + agentTypingTtl.inMilliseconds;
    return true;
  }

  void apply(AgentTypingEvent event) {
    _checkServer();
    final entries = _byChannel[event.channelId] ?? const <AgentTypingEntry>[];
    final index = entries.indexWhere(
      (e) => e.agentId == event.agentId && e.callId == event.callId,
    );
    if (!event.started) {
      if (index < 0) return;
      _set(event.channelId, [...entries]..removeAt(index));
      _commit();
      return;
    }
    final now = _now();
    if (index < 0 && _isClearedCall(event.agentId, event.callId, now)) return;
    final deadline = localTypingDeadline(event.expiresAt, now);
    final entry = AgentTypingEntry(
      agentId: event.agentId,
      callId: event.callId,
      channelId: event.channelId,
      parentMessageId: event.parentMessageId,
      startedAt: index < 0 ? now : entries[index].startedAt,
      deadline: deadline,
    );
    _set(
      event.channelId,
      index < 0 ? [...entries, entry] : ([...entries]..[index] = entry),
    );
    _commit();
  }

  void _set(String channelId, List<AgentTypingEntry> entries) {
    if (entries.isEmpty) {
      _byChannel.remove(channelId);
    } else {
      _byChannel[channelId] = entries;
    }
  }

  bool _removeWhere(bool Function(AgentTypingEntry) drop) {
    var changed = false;
    for (final channelId in _byChannel.keys.toList()) {
      final entries = _byChannel[channelId]!;
      final kept = entries.where((e) => !drop(e)).toList();
      if (kept.length == entries.length) continue;
      changed = true;
      _set(channelId, kept);
    }
    return changed;
  }

  void clearForMessage(Map<dynamic, dynamic> message) {
    if (message['senderType'] != 'agent') return;
    final agentId = message['senderId'], channelId = message['channelId'];
    if (agentId is! String || channelId is! String) return;
    final context = message['conversationContext'];
    final cleared = <AgentTypingEntry>[];
    bool Function(AgentTypingEntry) drop;
    if (context is Map && context['channelType'] == 'thread') {
      final parent = context['parentMessageId'];
      if (parent is! String) return;
      drop = (e) => e.agentId == agentId && e.parentMessageId == parent;
    } else {
      drop = (e) =>
          e.channelId == channelId &&
          e.agentId == agentId &&
          e.parentMessageId == null;
    }
    if (!_removeWhere((e) {
      final gone = drop(e);
      if (gone) cleared.add(e);
      return gone;
    })) {
      return;
    }
    _rememberCleared(cleared, _now());
    _commit();
  }

  void pruneExpired() {
    final now = _now();
    if (_removeWhere((e) => e.deadline <= now)) {
      _commit();
    } else {
      _scheduleExpiry();
    }
  }

  void clear() {
    _clearedCalls.clear();
    if (_byChannel.isEmpty) return;
    _byChannel.clear();
    _commit();
  }

  void _scheduleExpiry() {
    _expiry?.cancel();
    _expiry = null;
    var next = -1;
    for (final entries in _byChannel.values) {
      for (final entry in entries) {
        if (next < 0 || entry.deadline < next) next = entry.deadline;
      }
    }
    if (next < 0) return;
    _expiry = Timer(Duration(milliseconds: math.max(16, next - _now())), () {
      _expiry = null;
      pruneExpired();
    });
  }

  List<String> typingAgentIds(String? channelId, String? parentMessageId) {
    _checkServer();
    if (channelId == null) return const [];
    final ids = <String>[];
    for (final entry in _byChannel[channelId] ?? const <AgentTypingEntry>[]) {
      if (entry.parentMessageId != parentMessageId) continue;
      if (!ids.contains(entry.agentId)) ids.add(entry.agentId);
    }
    return ids;
  }

  void dispose() {
    unawaited(_subscription?.cancel());
    _subscription = null;
    _listeners.clear();
    _reset();
  }
}
