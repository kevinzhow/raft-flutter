// Task per-task mode, the Web v1.45 utils/taskConversation.ts helpers.
// A task owns its discussion (a `channels.type = 'task'` sub-conversation
// keyed by the task, not a message's thread) and hangs under the message it
// was created from (`sourceMessageId`). Task v2 is the only task
// implementation (`task_v2_conversations_v0` is retired: no server code reads
// it, featureFlags.ts:161), so only a legacy task (no message at all) differs.
import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart' show raftTaskReferenceSeparator, raftText;

/// Web ThreadPanelComposer: the composer's placeholder, "Message this task"
/// in a task's own conversation (`hideParentMessage`), else "Message thread".
String threadComposerHint(BuildContext context, bool task) =>
    raftText(context, task ? 'Message this task' : 'Message thread');

/// Web `directTaskConversationChannelId`: the conversation this server can use
/// directly. A joint channel's local conversation is answered by
/// `POST /tasks/:id/conversation` instead.
String? directTaskConversationChannelId(Map<String, dynamic> task) {
  final id = task['conversationChannelId'];
  if (id is! String || id.isEmpty) return null;
  return task['channelType'] == 'joint' ? null : id;
}

/// The message a task hangs under: its source, or its host message on a
/// server whose DTO has no `sourceMessageId` (Web ChatPanel `tasksByMessageId`,
/// ChatPanel.tsx:1136). Null for a task created without one (a channel-only
/// task).
String? taskAnchorMessageId(Map<String, dynamic> task) {
  if (task.containsKey('sourceMessageId')) {
    final source = task['sourceMessageId'];
    return source is String && source.isNotEmpty ? source : null;
  }
  final message = task['messageId'];
  return message is String && message.isNotEmpty ? message : null;
}

/// `task:<taskId>`, the item of a task-keyed `task=<channelId>:task:<taskId>`
/// URL (Web formatTaskConversationParam).
const taskConversationItemPrefix = 'task:';

/// The task id of a task-keyed URL item, else null (message-keyed).
String? taskIdOfTaskItem(String itemId) =>
    itemId.startsWith(taskConversationItemPrefix) &&
        itemId.length > taskConversationItemPrefix.length
    ? itemId.substring(taskConversationItemPrefix.length)
    : null;

/// The URL item a task opens with: task-keyed on its own conversation, its id
/// for a legacy one (Web useOpenTask.ts:38, the read-only legacy panel).
String? taskSurfaceItemId(Map<String, dynamic> row) {
  if (row['isLegacy'] == true) return row['id'] as String?;
  if (row['id'] is String) return '$taskConversationItemPrefix${row['id']}';
  return row['messageId'] as String?;
}

/// What a task's Source property shows (Web `taskSourceDisplay`).
sealed class TaskSourceDisplay {
  const TaskSourceDisplay();
}

class TaskSourceMessage extends TaskSourceDisplay {
  const TaskSourceMessage(this.id);
  final String id;
}

class TaskSourceNotRecorded extends TaskSourceDisplay {
  const TaskSourceNotRecorded();
}

TaskSourceDisplay? taskSourceDisplay(Map<String, dynamic> task) {
  final source = task['sourceMessageId'];
  final sourceId = source is String && source.isNotEmpty ? source : null;
  final recorded = task['sourceRecorded'];
  if (recorded is bool) {
    return recorded && sourceId != null
        ? TaskSourceMessage(sourceId)
        : const TaskSourceNotRecorded();
  }
  final host = task.containsKey('hostMessageId')
      ? task['hostMessageId']
      : task['messageId'];
  if (sourceId == null || sourceId == host) return null;
  return TaskSourceMessage(sourceId);
}

/// The canonical address of a task from its task DTO.
String formatTaskConversationRef(
  Map<String, dynamic> task, {
  String? dmPeerName,
  String? loungeHandle,
}) => formatTaskConversationAddress(
  taskNumber: task['taskNumber'],
  channelName: '${task['channelName'] ?? ''}',
  channelType: '${task['channelType'] ?? ''}',
  dmPeerName: dmPeerName,
  loungeHandle: loungeHandle,
);

/// Web `formatTaskConversationRef`: `#channel:#7`, `dm:@peer:#7`,
/// `lounge:@agent:#7`, or `#7` while the conversation is unknown.
String formatTaskConversationAddress({
  required Object? taskNumber,
  String? channelName,
  String? channelType,
  String? dmPeerName,
  String? loungeHandle,
}) {
  if (loungeHandle != null && loungeHandle.isNotEmpty) {
    return 'lounge:@$loungeHandle$raftTaskReferenceSeparator$taskNumber';
  }
  if (channelType == 'dm') {
    return dmPeerName != null && dmPeerName.isNotEmpty
        ? 'dm:@$dmPeerName$raftTaskReferenceSeparator$taskNumber'
        : '#$taskNumber';
  }
  final name = (channelName ?? '').replaceFirst(RegExp('^#'), '');
  return name.isEmpty
      ? '#$taskNumber'
      : '#$name$raftTaskReferenceSeparator$taskNumber';
}

/// Web `getTaskStatusOptions` (taskStatusUi.ts:82): every status from any
/// status (the server has no transition table), without `in_review` on a task
/// (retired) and without `backlog` on a legacy one (refused there); a task
/// already in one keeps it as its current option.
List<String> taskStatusOptions(Map<String, dynamic> task) {
  final current = task['status'];
  // Every task but a legacy one (no message at all) is a task v2 task.
  final v2 = task['isLegacy'] != true;
  return [
    for (final status in const [
      'backlog',
      'todo',
      'in_progress',
      'in_review',
      'done',
      'closed',
    ])
      if (!(v2 && status == 'in_review' && current != 'in_review') &&
          !(!v2 && status == 'backlog' && current != 'backlog'))
        status,
  ];
}
