library;

enum SubagentState { running, done, failed, ceiling, stopped, ended }

enum SubagentPresence { busy, error, online }

class SubagentGroup {
  SubagentGroup({
    required this.key,
    required this.startedAt,
    required this.lastAt,
  }) : state = SubagentState.ended;

  final String key;

  String? parentToolUseId;

  String? title;
  String? subagentType;

  String? taskId;
  SubagentState state;
  num startedAt;

  num? endedAt;

  num lastAt;

  int steps = 0;

  String? lastToolName;

  final List<Map<String, dynamic>> items = [];
}

Map<String, dynamic>? _entryOf(Map row) {
  final entry = row['entry'];
  return entry is Map ? Map<String, dynamic>.from(entry) : null;
}

Map<String, dynamic>? subagentLineageOf(Map row) {
  final entry = row['entry'];
  final lineage = entry is Map ? entry['subagent'] : null;
  return lineage is Map ? Map<String, dynamic>.from(lineage) : null;
}

String? _string(Object? value) =>
    value is String && value.isNotEmpty ? value : null;

Map<String, dynamic> _withoutLineage(Map row) {
  final entry = Map<String, dynamic>.from(row['entry'] as Map)
    ..remove('subagent');
  return {...Map<String, dynamic>.from(row), 'entry': entry};
}

String? subagentTitleFromSpawnSummary(String toolInput) {
  final text = toolInput
      .replaceFirst(RegExp(r'^spawnAgent(?::\s*|$)'), '')
      .trim();
  return text.isEmpty ? null : text;
}

bool? _lifecycleOf(Map<String, dynamic> entry, Map<String, dynamic> lineage) {
  final lifecycleRow =
      (entry['kind'] == 'status' &&
          entry['detailKind'] == 'subagent_activity') ||
      entry['kind'] == 'system';
  if (!lifecycleRow) return null;
  return switch (lineage['phase']) {
    'started' || 'progress' => true,
    'notification' || 'ended' => false,
    _ => null,
  };
}

String? Function(Map<String, dynamic> lineage) subagentKeyResolver(
  List<Map<String, dynamic>> log,
) {
  final tasksByCall = <String, Set<String>>{};
  for (final row in log) {
    final lineage = subagentLineageOf(row);
    final call = _string(lineage?['parentToolUseId']);
    final task = _string(lineage?['taskId']);
    if (call != null && task != null) {
      (tasksByCall[call] ??= <String>{}).add(task);
    }
  }
  return (lineage) {
    final call = _string(lineage['parentToolUseId']);
    final taskOwn = _string(lineage['taskId']);
    if (call == null) return taskOwn;
    final tasks = tasksByCall[call];
    final task =
        taskOwn ?? (tasks != null && tasks.length == 1 ? tasks.first : null);
    return task != null ? '$call\u0000$task' : call;
  };
}

List<SubagentGroup> groupSubagents(List<Map<String, dynamic>> log) {
  final groups = <String, SubagentGroup>{};
  final spawnSummaries = <String, ({String text, num at})>{};
  final keyOf = subagentKeyResolver(log);
  for (final row in log) {
    final entry = _entryOf(row);
    if (entry == null) continue;
    final at = row['timestamp'] as num;
    final callId = _string(entry['callId']);
    final toolInput = _string(entry['toolInput']);
    if (entry['kind'] == 'tool_start' && callId != null && toolInput != null) {
      spawnSummaries[callId] = (text: toolInput, at: at);
    }
    final lineage = subagentLineageOf(row);
    if (lineage == null) continue;
    final key = keyOf(lineage);
    if (key == null) continue;
    final group = groups.putIfAbsent(
      key,
      () => SubagentGroup(key: key, startedAt: at, lastAt: at),
    );
    group.parentToolUseId ??= _string(lineage['parentToolUseId']);
    group.subagentType ??= _string(lineage['subagentType']);
    group.taskId ??= _string(lineage['taskId']);
    group.lastAt = at;
    final opens = _lifecycleOf(entry, lineage);
    if (opens == true) {
      group.state = SubagentState.running;
      group.endedAt = null;
      continue;
    }
    if (opens == false) {
      group.state = switch (lineage['outcome']) {
        'done' => SubagentState.done,
        'failed' => SubagentState.failed,
        'ceiling' => SubagentState.ceiling,
        'stopped' => SubagentState.stopped,
        _ => SubagentState.ended,
      };
      group.endedAt = at;
      continue;
    }
    if (entry['kind'] == 'status' &&
        entry['detailKind'] == 'subagent_activity') {
      continue;
    }
    if (entry['kind'] == 'tool_start') {
      group.steps += 1;
      group.lastToolName = _string(entry['toolName']);
    }
    group.items.add(_withoutLineage(row));
  }
  for (final group in groups.values) {
    if (group.state != SubagentState.running && group.endedAt == null) {
      group.endedAt = group.lastAt;
    }
    final call = group.parentToolUseId;
    final spawn = call == null ? null : spawnSummaries[call];
    if (spawn != null) {
      group.title = subagentTitleFromSpawnSummary(spawn.text);
      if (spawn.at < group.startedAt) group.startedAt = spawn.at;
    }
  }
  final out = groups.values.toList();
  final indexed = out.indexed.toList()
    ..sort((a, b) {
      final running =
          (b.$2.state == SubagentState.running ? 1 : 0) -
          (a.$2.state == SubagentState.running ? 1 : 0);
      if (running != 0) return running;
      final recent = b.$2.startedAt.compareTo(a.$2.startedAt);
      return recent != 0 ? recent : a.$1.compareTo(b.$1);
    });
  return [for (final g in indexed) g.$2];
}

SubagentPresence? subagentRowPresence(Map<String, dynamic>? lineage) =>
    switch (lineage?['phase']) {
      'started' || 'progress' => SubagentPresence.busy,
      'notification' || 'ended' =>
        lineage!['outcome'] == 'failed'
            ? SubagentPresence.error
            : SubagentPresence.online,
      _ => null,
    };
