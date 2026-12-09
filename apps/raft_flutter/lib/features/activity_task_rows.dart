import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/source_time_formatter.dart' show sourceTimeNow;
import '../data/task_waiting_on_you.dart';
import 'tasks_page/task_card_facts.dart' show shortRelativeTime;

/// Thread-row task label `#N @claimant` (ThreadsInbox.tsx task badge).
String activityTaskLabel(Map<String, dynamic> row) {
  final claimant = row['taskClaimedByName'];
  return '#${row['taskNumber']}'
      '${claimant is String && claimant.isNotEmpty ? ' @$claimant' : ''}';
}

/// The status of a task conversation, or of a legacy task's source thread.
/// A live unassignment also removes an outdated handoff marker in place.
List<Map<String, dynamic>> applyTaskToActivityRows(
  List<Map<String, dynamic>> rows,
  Map task, {
  String? viewerId,
}) {
  final taskId = task['id'], messageId = task['messageId'];
  final status = task['status'];
  final number = task['taskNumber'];
  if (status is! String) return rows;
  final claimant = task['claimedByName'];
  final name = claimant is String ? claimant : null;
  final stopsWaiting =
      !taskWaitingStatuses.contains(status) ||
      (task.containsKey('claimedByType') && task['claimedByType'] != 'user') ||
      (viewerId != null &&
          task.containsKey('claimedById') &&
          task['claimedById'] != viewerId);
  var next = rows;
  for (final (index, row) in rows.indexed) {
    if (row['kind'] != 'thread') continue;
    final taskConversation = row['conversationKind'] == 'task';
    final matches = taskConversation
        ? taskId is String && row['taskId'] == taskId
        : messageId is String &&
              number is num &&
              row['parentMessageId'] == messageId;
    if (!matches) continue;
    final removeWaiting =
        taskConversation && stopsWaiting && row.containsKey('waiting');
    final taskNumber = number is num ? number : row['taskNumber'];
    if (row['taskNumber'] == taskNumber &&
        row['taskStatus'] == status &&
        row['taskClaimedByName'] == name &&
        !removeWaiting) {
      continue;
    }
    if (identical(next, rows)) next = List.of(rows);
    next[index] = {
      ...row,
      'taskNumber': taskNumber,
      'taskStatus': status,
      'taskClaimedByName': name,
    };
    if (removeWaiting) next[index].remove('waiting');
  }
  return next;
}

(List<Map<String, dynamic>>, List<Map<String, dynamic>>) applyActivityTaskEvent(
  List<Map<String, dynamic>> rows,
  List<Map<String, dynamic>> acceptedRows,
  Map payload,
  String? viewerId,
  String? serverId,
) {
  final eventServerId = payload['serverId'];
  if (eventServerId is String && eventServerId != serverId) {
    return (rows, acceptedRows);
  }
  final tasks = [
    if (payload['tasks'] case final List values) ...values.whereType<Map>(),
    if (payload['task'] case final Map task) task,
  ];
  for (final task in tasks) {
    rows = applyTaskToActivityRows(rows, task, viewerId: viewerId);
    acceptedRows = applyTaskToActivityRows(
      acceptedRows,
      task,
      viewerId: viewerId,
    );
  }
  return (rows, acceptedRows);
}

String activityTaskWaitingDetail(
  BuildContext context,
  TaskWaitingOnYou waiting,
  String status,
) {
  final time = shortRelativeTime(
    waiting.since,
    sourceTimeNow(),
    zh: Localizations.localeOf(context).languageCode == 'zh',
  );
  final who = switch (waiting) {
    TaskWaitingOnYou(:final assignedBy?) => raftFormat(
      context,
      '{name} assigned it to you · {time}',
      {'name': assignedBy, 'time': time},
    ),
    TaskWaitingOnYou(via: 'claim') => raftFormat(
      context,
      'You took it · {time}',
      {'time': time},
    ),
    _ => raftFormat(context, 'Assigned to you · {time}', {'time': time}),
  };
  final reason = waiting.reason;
  return raftFormat(
    context,
    reason == null ? '{status} · {who}' : '{status} · {who} · {reason}',
    {'status': status, 'who': who, 'reason': ?reason},
  );
}
