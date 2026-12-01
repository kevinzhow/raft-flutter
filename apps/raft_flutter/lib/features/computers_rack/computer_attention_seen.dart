import 'dart:convert';

import '../../data/device_preferences.dart';
import '../../data/workspace_controller.dart';
import '../../data/workspace_entity_directory.dart';
import 'computers_rack_model.dart';

const _pairSeparator = '\u0000';

List<String> computerAttentionPairs(Iterable<RackMachine> machines) {
  final pairs = <String>[];
  for (final m in machines) {
    final id = m['id'];
    if (id is! String) continue;
    final needs = serverNeedsAttention(m);
    if (needs != null) {
      if (needs) pairs.add('$id${_pairSeparator}attention');
      continue;
    }
    if (m['isComputer'] == true && m['computerUpgradeAvailable'] == true) {
      pairs.add('$id${_pairSeparator}upgrade');
    }
    if (m['status'] == 'offline') pairs.add('$id${_pairSeparator}offline');
  }
  return pairs..sort();
}

String computerAttentionSeenStorageKey(String userId, String serverId) =>
    'slock:computers-attention:seen:$userId:$serverId';

List<String> readComputerAttentionSeen(String key) {
  final raw = DevicePreferences.current?.getString(key);
  if (raw == null) return const [];
  try {
    final value = jsonDecode(raw);
    return value is List
        ? [
            for (final p in value)
              if (p is String) p,
          ]
        : const [];
  } catch (_) {
    return const [];
  }
}

void writeComputerAttentionSeen(String key, List<String> pairs) {
  final prefs = DevicePreferences.current;
  if (prefs == null) return;
  if (pairs.isEmpty) {
    prefs.remove(key);
  } else {
    prefs.setString(key, jsonEncode(pairs));
  }
}

final _seenByKey = <String, List<String>>{};

List<String> _seen(String key) =>
    _seenByKey[key] ?? readComputerAttentionSeen(key);

void _setSeen(String key, List<String> pairs) {
  _seenByKey[key] = pairs;
  writeComputerAttentionSeen(key, pairs);
}

bool _same(List<String> a, List<String> b) =>
    a.length == b.length && b.every(a.toSet().contains);

bool computerAttentionDot({
  required String? userId,
  required String? serverId,
  required bool guest,
  required bool loaded,
  required Iterable<RackMachine> machines,
}) {
  if (guest || userId == null || serverId == null) return false;
  final key = computerAttentionSeenStorageKey(userId, serverId);
  final current = computerAttentionPairs(machines);
  var seen = _seen(key);
  if (loaded) {
    final pruned = [
      for (final p in seen)
        if (current.contains(p)) p,
    ];
    if (pruned.length != seen.length) _setSeen(key, seen = pruned);
  }
  if (current.isEmpty) return false;
  final seenSet = seen.toSet();
  return current.any((p) => !seenSet.contains(p));
}

void markComputerAttentionSeen({
  required String? userId,
  required String? serverId,
  required bool guest,
  required bool loaded,
  required Iterable<RackMachine> machines,
}) {
  if (guest || !loaded || userId == null || serverId == null) return;
  final key = computerAttentionSeenStorageKey(userId, serverId);
  final next = computerAttentionPairs(machines);
  if (_same(_seen(key), next)) return;
  _setSeen(key, next);
}

bool computerAttentionDotFor(WorkspaceController w) {
  final directory = w.services.entityDirectory;
  return computerAttentionDot(
    userId: w.client.user?.id,
    serverId: w.server?.id,
    guest: w.server?.string('role') == 'guest',
    loaded:
        directory.state(WorkspaceEntityKind.computers).loaded &&
        directory.settled(WorkspaceEntityKind.computers),
    machines: directory.rows(WorkspaceEntityKind.computers),
  );
}

void markComputerAttentionSeenFor(WorkspaceController w) {
  final directory = w.services.entityDirectory;
  markComputerAttentionSeen(
    userId: w.client.user?.id,
    serverId: w.server?.id,
    guest: w.server?.string('role') == 'guest',
    loaded:
        directory.state(WorkspaceEntityKind.computers).loaded &&
        directory.settled(WorkspaceEntityKind.computers),
    machines: directory.rows(WorkspaceEntityKind.computers),
  );
}

({int count, int total}) computerAttentionCounts(WorkspaceController w) {
  final machines = w.services.entityDirectory
      .rows(WorkspaceEntityKind.computers)
      .toList();
  final ids = {
    for (final pair in computerAttentionPairs(machines))
      pair.split(_pairSeparator).first,
  };
  return (count: ids.length, total: machines.length);
}
