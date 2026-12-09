/// A task waits on an assignee while work is open.
const taskWaitingStatuses = {'todo', 'in_progress', 'in_review'};
const taskWaitingFlagKey = 'task_waiting_on_you_v0';

Iterable<Map> activityTaskEvents(Map payload) sync* {
  if (payload['tasks'] case final List values) yield* values.whereType<Map>();
  if (payload['task'] case final Map task) yield task;
}

bool taskWaitsOnViewer(Map task, String? viewerId) =>
    viewerId != null &&
    taskWaitingStatuses.contains(task['status']) &&
    task['claimedByType'] == 'user' &&
    task['claimedById'] == viewerId;

/// The server's handoff receipt on a task conversation's Activity row.
class TaskWaitingOnYou {
  const TaskWaitingOnYou._(this.since, this.via, this.assignedBy, this.reason);

  final String since, via;
  final String? assignedBy, reason;

  static TaskWaitingOnYou? fromRow(Map<String, dynamic> row) {
    final waiting = row['waiting'];
    if (row['conversationKind'] != 'task' ||
        !taskWaitingStatuses.contains(row['taskStatus']) ||
        waiting is! Map) {
      return null;
    }
    final since = waiting['since'], via = waiting['via'];
    if (since is! String ||
        DateTime.tryParse(since) == null ||
        via is! String ||
        !const {'claim', 'assign', 'system'}.contains(via)) {
      return null;
    }
    if (via != 'assign') return TaskWaitingOnYou._(since, via, null, null);

    final assigner = waiting['assignedBy'];
    final name = switch (assigner) {
      {
        'type': 'agent' || 'user',
        'id': final String id,
        'name': final String name,
      }
          when id.isNotEmpty && name.trim().isNotEmpty =>
        name,
      _ => null,
    };
    final reason = waiting['reason'];
    return TaskWaitingOnYou._(
      since,
      via,
      name,
      reason is String && reason.trim().isNotEmpty
          ? '$reason${waiting['reasonTruncated'] == true ? '…' : ''}'
          : null,
    );
  }
}
