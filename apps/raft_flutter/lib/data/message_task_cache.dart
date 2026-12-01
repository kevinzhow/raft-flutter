import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';

import 'resource_row_reconcile.dart' show rowDeepEquals;
import 'source_task_bucket.dart';
import 'task_board_reconcile.dart' show mergeTaskFields;
import 'workspace_message_host.dart';

const messageTaskStatuses = [
  'backlog',
  'todo',
  'in_progress',
  'in_review',
  'done',
  'closed',
];

String _principal(RaftClient client) {
  final origin = client.origin,
      generation = client.generation,
      user = client.user?.id,
      server = client.serverId;
  final last = _lastPrincipal;
  if (last != null &&
      last.origin == origin &&
      last.generation == generation &&
      last.user == user &&
      last.server == server) {
    return last.encoded;
  }
  final encoded = jsonEncode([origin, generation, user, server]);
  _lastPrincipal = (
    origin: origin,
    generation: generation,
    user: user,
    server: server,
    encoded: encoded,
  );
  return encoded;
}

({
  Object? origin,
  Object? generation,
  Object? user,
  Object? server,
  String encoded,
})?
_lastPrincipal;

String messageTaskIdentity(WorkspaceMessageHost host) {
  final w = host.messageDomain;
  final principal = _principal(w.transport.client),
      role = w.context.server?.string('role');
  final last = _lastIdentity;
  if (last != null && last.principal == principal && last.role == role) {
    return last.encoded;
  }
  final encoded = jsonEncode([principal, role]);
  _lastIdentity = (principal: principal, role: role, encoded: encoded);
  return encoded;
}

({String principal, String? role, String encoded})? _lastIdentity;

RaftChannel? _channel(WorkspaceMessageHost host, String channelId) {
  final w = host.messageDomain;
  return w.presentation.channel?.id == channelId
      ? w.presentation.channel
      : [
          ...w.channels.channels,
          ...w.channels.dms,
        ].where((c) => c.id == channelId).firstOrNull;
}

String messageTaskChannelAuthority(
  WorkspaceMessageHost host,
  String channelId,
) {
  final w = host.messageDomain;
  final channel = _channel(w, channelId);
  return jsonEncode([
    channel?.joined,
    channel?.archived,
    channel?.json['channelCapabilities'],
  ]);
}

bool acceptedMessageTask(Object? raw, String channelId) =>
    raw is Map &&
    raw['channelId'] == channelId &&
    raw['messageId'] is String &&
    raw['id'] is String &&
    raw['taskNumber'] is int &&
    raw['title'] is String &&
    messageTaskStatuses.contains(raw['status']);

class _Bucket {
  Map<String, Map<String, dynamic>> byMessage = const {};
  bool loaded = false, stale = true;
  DateTime? acceptedAt;
  int ticket = 0, inFlight = 0;

  final touched = <String, Map<String, dynamic>?>{};
}

final _caches = Expando<MessageTaskCache>();

class MessageTaskCache extends ChangeNotifier {
  MessageTaskCache._(this.client) {
    client.events.listen(_event);
  }

  factory MessageTaskCache.of(RaftClient client) =>
      _caches[client] ??= MessageTaskCache._(client);

  static const maxAge = Duration(minutes: 5);

  final RaftClient client;
  String? _principalKey;

  final _scopes = <String, Map<String, _Bucket>>{};
  Iterable<_Bucket> get _all => _scopes.values.expand((s) => s.values);

  Map<String, _Bucket> _bind(WorkspaceMessageHost host) {
    final w = host.messageDomain;
    final principal = _principal(client);
    if (_principalKey != principal) {
      final had = _all.any((b) => b.loaded);
      _principalKey = principal;
      _scopes.clear();
      if (had) notifyListeners();
    }
    final identity = messageTaskIdentity(w);
    var scope = _scopes.remove(identity);
    if (scope == null) {
      scope = {};
      for (final bucket in _all) {
        bucket.stale = true;
      }
    }
    _scopes[identity] = scope;
    while (_scopes.length > 2) {
      _scopes.remove(_scopes.keys.first);
    }
    return scope;
  }

  Map<String, Map<String, dynamic>>? tasks(
    WorkspaceMessageHost host,
    String channelId,
  ) {
    final w = host.messageDomain;
    if (_principalKey != _principal(client)) return null;
    final bucket = _scopes[messageTaskIdentity(w)]?[channelId];
    return bucket != null && bucket.loaded ? bucket.byMessage : null;
  }

  bool needsRevalidation(WorkspaceMessageHost host, String channelId) {
    final w = host.messageDomain;
    if (_principalKey != _principal(client)) return true;
    final bucket = _scopes[messageTaskIdentity(w)]?[channelId];
    if (bucket == null || !bucket.loaded || bucket.stale) return true;
    final at = bucket.acceptedAt;
    return at == null || DateTime.now().difference(at) > maxAge;
  }

  void markStale(String channelId) {
    for (final scope in _scopes.values) {
      scope[channelId]?.stale = true;
    }
  }

  void evict(String channelId) {
    var had = false;
    for (final scope in _scopes.values) {
      if (scope.remove(channelId) case final bucket?) {
        had = had || bucket.loaded;
      }
    }
    if (had) notifyListeners();
  }

  Future<void> warm(WorkspaceMessageHost host, String channelId) {
    final w = host.messageDomain;
    final channel = _channel(w, channelId);
    if (channel == null ||
        channel.type == 'thread' ||
        channel.json['readOnlyReason'] != null ||
        w.transport.client.user == null ||
        !w.context.can('viewChannel', resource: channel) ||
        !needsRevalidation(w, channelId) ||
        (_scopes[messageTaskIdentity(w)]?[channelId]?.inFlight ?? 0) > 0) {
      return Future.value();
    }
    return revalidate(w, channelId);
  }

  Future<void> revalidate(WorkspaceMessageHost host, String channelId) async {
    final w = host.messageDomain;
    final identity = messageTaskIdentity(w);
    final scope = _bind(w);
    final bucket = scope.putIfAbsent(channelId, _Bucket.new);
    final ticket = ++bucket.ticket;
    final authority = messageTaskChannelAuthority(w, channelId);
    bucket.inFlight++;
    dynamic result;
    try {
      result = await readSourceTaskBucket(w, channelId);
    } catch (_) {
      return;
    } finally {
      bucket.inFlight--;
    }
    if (identity != messageTaskIdentity(w) ||
        !identical(_scopes[identity], scope) ||
        !identical(scope[channelId], bucket) ||
        ticket != bucket.ticket ||
        authority != messageTaskChannelAuthority(w, channelId) ||
        result is! Map ||
        result['tasks'] is! List) {
      return;
    }
    final channel = _channel(w, channelId);
    if (channel != null && !w.context.can('viewChannel', resource: channel)) {
      evict(channelId);
      return;
    }
    final byId = <String, Map<String, dynamic>>{};
    for (final raw in result['tasks'] as List) {
      if (acceptedMessageTask(raw, channelId)) {
        byId[raw['id']] = Map<String, dynamic>.from(raw);
      }
    }
    for (final MapEntry(key: id, value: fact) in bucket.touched.entries) {
      if (fact == null) {
        byId.remove(id);
      } else {
        final next = byId[id] == null ? fact : mergeTaskFields(byId[id]!, fact);
        if (acceptedMessageTask(next, channelId)) {
          byId[id] = next;
        } else if (fact['channelId'] != null &&
            fact['channelId'] != channelId) {
          byId.remove(id);
        }
      }
    }
    if (bucket.inFlight == 0) bucket.touched.clear();
    final previous = bucket.byMessage;
    final next = <String, Map<String, dynamic>>{};
    for (final task in byId.values) {
      final id = task['messageId'] as String;
      final old = previous[id];
      next[id] = old != null && rowDeepEquals(old, task)
          ? old
          : Map.unmodifiable(task);
    }
    final changed =
        !bucket.loaded ||
        next.length != previous.length ||
        next.entries.any((e) => !identical(previous[e.key], e.value));
    bucket
      ..byMessage = Map.unmodifiable(next)
      ..loaded = true
      ..stale = false
      ..acceptedAt = DateTime.now();
    if (changed) notifyListeners();
  }

  void _event(RaftEvent event) {
    switch (event.name) {
      case 'connected' || 'disconnected':
        for (final bucket in _all) {
          bucket.stale = true;
        }
        if (event.name == 'connected' && _all.isNotEmpty) {
          notifyListeners();
        }
      case 'channel:removed':
        final payload = event.payload;
        if (payload is Map && payload['channelId'] is String) {
          evict(payload['channelId']);
        }
      case 'task:created' || 'task:updated' || 'task:deleted':
        _patch(event);
    }
  }

  void _patch(RaftEvent event) {
    final payload = event.payload;
    if (_all.isEmpty) return;
    if (payload is Map &&
        payload['serverId'] is String &&
        payload['serverId'] != client.serverId) {
      return;
    }
    Map<String, dynamic>? task(Object? raw) => raw is Map && raw['id'] is String
        ? Map<String, dynamic>.from(raw)
        : null;
    final patches = <String, Map<String, dynamic>?>{};
    if (payload is Map) {
      switch (event.name) {
        case 'task:created':
          final list = payload['tasks'] is List
              ? payload['tasks'] as List
              : [payload['task']];
          for (final raw in list) {
            if (task(raw) case final next?) patches[next['id']] = next;
          }
        case 'task:updated':
          final next =
              task(payload['task']) ??
              (payload['status'] is String ? task(payload) : null);
          if (next != null) patches[next['id']] = next;
        case 'task:deleted':
          final id =
              payload['taskId'] ??
              task(payload['task'])?['id'] ??
              payload['id'];
          if (id is String) patches[id] = null;
      }
    }
    if (patches.isEmpty) {
      for (final bucket in _all) {
        bucket.stale = true;
      }
      notifyListeners();
      return;
    }
    var changed = false;
    var stale = false;
    for (final MapEntry(key: id, value: fact) in patches.entries) {
      for (final MapEntry(key: channelId, value: bucket)
          in <MapEntry<String, _Bucket>>[
            for (final scope in _scopes.values) ...scope.entries,
          ]) {
        final existing = bucket.byMessage.values
            .where((row) => row['id'] == id)
            .firstOrNull;
        final belongs =
            fact != null &&
            (fact['channelId'] ?? existing?['channelId']) == channelId;
        if (existing == null && !belongs) continue;
        if (bucket.inFlight > 0) {
          final prior = bucket.touched[id];
          bucket.touched[id] = fact == null
              ? null
              : prior == null
              ? fact
              : mergeTaskFields(prior, fact);
        }
        if (!bucket.loaded) continue;
        final next = fact == null
            ? null
            : existing == null
            ? fact
            : mergeTaskFields(existing, fact);
        final rows = <String, Map<String, dynamic>>{...bucket.byMessage};
        if (existing != null) rows.remove(existing['messageId']);
        if (next != null && acceptedMessageTask(next, channelId)) {
          final key = next['messageId'] as String;
          rows[key] = existing != null && rowDeepEquals(existing, next)
              ? existing
              : Map.unmodifiable(next);
        } else if (next != null && belongs) {
          if (existing != null) rows[existing['messageId']] = existing;
          bucket.stale = true;
          stale = true;
        }
        if (rows.length == bucket.byMessage.length &&
            rows.entries.every(
              (e) => identical(bucket.byMessage[e.key], e.value),
            )) {
          continue;
        }
        bucket.byMessage = Map.unmodifiable(rows);
        changed = true;
      }
    }
    if (changed || stale) notifyListeners();
  }
}
