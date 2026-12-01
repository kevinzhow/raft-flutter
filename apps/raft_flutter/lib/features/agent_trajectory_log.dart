import 'dart:convert';

import 'tool_display.dart' show hideToolStartInActivityLog;

List<Map<String, dynamic>> mergeAgentTrajectoryLog(
  List<Map<String, dynamic>> existing,
  List<Map<String, dynamic>> incoming,
) {
  if (incoming.isEmpty) return existing;
  final merged = [...existing];
  bool identity(Map<String, dynamic> row) =>
      ['serverSeq', 'launchId', 'clientSeq', 'probeId'].any(row.containsKey);
  String entryKey(Map<String, dynamic> row) {
    final entry = Map<String, dynamic>.from(row['entry'] as Map);
    final keys = entry.keys.toList()..sort();
    return jsonEncode({for (final key in keys) key: entry[key]});
  }

  String visible(Map<String, dynamic> row) =>
      '${row['timestamp']}:${entryKey(row)}';
  String exact(Map<String, dynamic> row) => jsonEncode([
    row['timestamp'],
    row['serverSeq'] ?? 'na',
    row['launchId'] ?? '',
    row['clientSeq'] ?? '',
    row['probeId'] ?? '',
    entryKey(row),
  ]);
  for (final row in incoming) {
    if (merged.any((old) => exact(old) == exact(row))) continue;
    final duplicate = merged.indexWhere(
      (old) =>
          visible(old) == visible(row) &&
          ((old['entry'] as Map)['producerFactId'] is String ||
              !identity(old) ||
              !identity(row)),
    );
    if (duplicate >= 0) {
      if (!identity(merged[duplicate]) && identity(row)) {
        merged[duplicate] = row;
      }
    } else {
      merged.add(row);
    }
  }
  final indexed = merged.indexed.toList()
    ..sort((a, b) {
      final time = (a.$2['timestamp'] as num).compareTo(
        b.$2['timestamp'] as num,
      );
      if (time != 0) return time;
      final seq = ((a.$2['serverSeq'] as num?) ?? -1).compareTo(
        (b.$2['serverSeq'] as num?) ?? -1,
      );
      return seq != 0 ? seq : a.$1.compareTo(b.$1);
    });
  return [
    for (final row in indexed.skip(
      indexed.length > 500 ? indexed.length - 500 : 0,
    ))
      row.$2,
  ];
}

List<Map<String, dynamic>> admittedAgentTrajectoryRows(dynamic value) => [
  if (value is List)
    for (final row in value.whereType<Map>())
      if (row['timestamp'] is num &&
          (row['timestamp'] as num).isFinite &&
          row['entry'] is Map &&
          row.keys.every((key) => key is String) &&
          (row['entry'] as Map).keys.every((key) => key is String) &&
          ['serverSeq', 'clientSeq'].every(
            (key) =>
                row[key] == null ||
                (row[key] is num && (row[key] as num).isFinite),
          ) &&
          [
            'launchId',
            'probeId',
          ].every((key) => row[key] == null || row[key] is String))
        Map<String, dynamic>.from(row),
];

({String primary, String secondary}) agentTrajectoryStatusDisplay(
  String activity,
  String detail,
  String? detailKind,
) {
  if (activity == 'working' && detailKind == 'starting') {
    return (primary: 'Starting', secondary: '');
  }
  if (activity == 'online') {
    final lifecycle = switch (detailKind) {
      'computer_started' => 'Started',
      'computer_restarted' => 'Restarted',
      'computer_upgraded' => 'Upgraded',
      _ => null,
    };
    if (lifecycle != null) return (primary: lifecycle, secondary: '');
  }
  if (activity == 'error' && detailKind == 'computer_operation_failed') {
    return (primary: 'Computer operation failed', secondary: detail);
  }
  if (activity == 'offline') {
    final primary = switch (detailKind) {
      'stopped' => 'Stopped',
      'machine_disconnected' => 'Disconnected',
      'runtime_crashed' => 'Crashed',
      _ => 'Offline',
    };
    return (
      primary: primary,
      secondary: detailKind == 'runtime_crashed'
          ? detail
          : detailKind == 'stopped' && detail.isNotEmpty && detail != primary
          ? ' - $detail'
          : '',
    );
  }
  return (
    primary: switch (activity) {
      'online' => 'Idle',
      'thinking' => 'Thinking',
      'working' => 'Working',
      _ => activity,
    },
    secondary: detail,
  );
}

bool isVisibleTrajectoryRow(Map<String, dynamic> row) {
  final entry = row['entry'];
  if (entry is! Map) return false;
  if (entry['kind'] == 'status' && entry['detailKind'] == 'freshness_hold') {
    return false;
  }
  return entry['kind'] != 'tool_start' ||
      !hideToolStartInActivityLog('${entry['toolName']}');
}

String? freshnessHoldLabel(String? title) => switch (title?.trim()) {
  'Send held by freshness check' => 'Reading new messages before sending',
  'Task claim held by freshness check' =>
    'Reading new messages before claiming the task',
  'Task amendment held by freshness check' =>
    'Reading new messages before changing the task',
  'Task update held by freshness check' =>
    'Reading new messages before updating the task',
  _ => null,
};

({int count, String target})? parseFreshnessHoldText(String text) {
  final target = RegExp(
    r'^target: (.+)$',
    multiLine: true,
  ).firstMatch(text)?[1]?.trim();
  final count =
      RegExp(
        r'^new messages: (\d+) newer',
        multiLine: true,
      ).firstMatch(text)?[1] ??
      RegExp(
        r'^unreviewed synced context for this target: (\d+)',
        multiLine: true,
      ).firstMatch(text)?[1];
  return target != null && target.isNotEmpty && count != null
      ? (count: int.parse(count), target: target)
      : null;
}
