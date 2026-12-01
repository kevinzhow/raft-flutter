import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart' show raftText;

String threadComposerHint(BuildContext context, bool task) =>
    raftText(context, task ? 'Message this task' : 'Message thread');

bool isTaskV2Task(Map<String, dynamic> task) {
  if (task['isLegacy'] == true) return false;
  if (task['conversationAnchored'] == true) return true;
  final conversation = task['conversationChannelId'];
  if (conversation is String && conversation.isNotEmpty) return true;
  return task.containsKey('hostMessageId') && task['hostMessageId'] == null;
}

bool opensAsTaskConversation(Map<String, dynamic> task, bool taskV2Enabled) {
  if (task['isLegacy'] == true) return false;
  return taskV2Enabled || isTaskV2Task(task);
}

String? directTaskConversationChannelId(Map<String, dynamic> task) {
  final id = task['conversationChannelId'];
  if (id is! String || id.isEmpty) return null;
  return task['channelType'] == 'joint' ? null : id;
}

String? taskAnchorMessageId(Map<String, dynamic> task, bool taskV2Enabled) {
  if ((taskV2Enabled || isTaskV2Task(task)) &&
      task.containsKey('sourceMessageId')) {
    final source = task['sourceMessageId'];
    return source is String && source.isNotEmpty ? source : null;
  }
  final message = task['messageId'];
  return message is String && message.isNotEmpty ? message : null;
}

const taskConversationItemPrefix = 'task:';

String? taskIdOfTaskItem(String itemId) =>
    itemId.startsWith(taskConversationItemPrefix) &&
        itemId.length > taskConversationItemPrefix.length
    ? itemId.substring(taskConversationItemPrefix.length)
    : null;

String? taskSurfaceItemId(Map<String, dynamic> row, bool taskV2Enabled) {
  if (row['isLegacy'] == true) return row['id'] as String?;
  if (opensAsTaskConversation(row, taskV2Enabled) && row['id'] is String) {
    return '$taskConversationItemPrefix${row['id']}';
  }
  return row['messageId'] as String?;
}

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

String formatTaskConversationRef(
  Map<String, dynamic> task, {
  String? dmPeerName,
}) {
  final number = task['taskNumber'];
  if (task['channelType'] == 'dm') {
    return dmPeerName != null && dmPeerName.isNotEmpty
        ? 'dm:@$dmPeerName:#$number'
        : '#$number';
  }
  final name = '${task['channelName'] ?? ''}'.replaceFirst(RegExp('^#'), '');
  return name.isEmpty ? '#$number' : '#$name:#$number';
}

List<String> taskV2StatusOptions(
  Map<String, dynamic> task,
  bool taskV2Enabled,
) {
  final current = task['status'];
  final v2 = opensAsTaskConversation(task, taskV2Enabled);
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
