// The message menu's task action (Web MessageItem `openCreateFromMessage`,
// MessageItem.tsx:3457). A task is created FROM a message (CreateTaskDialog
// with `sourceMessageId`, it hangs under the message) and never converted:
// POST /tasks/convert-message answers 409 `task_v2_use_create`, and Web no
// longer sends it.
import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import 'create_task_dialog.dart';

/// The menu entry for a message without a task: "Create task from message".
RaftMessageContextMenuItem messageTaskMenuItem(
  RaftMessageContextMenuItem Function(String, String, Widget) item,
) => item(
  'task-from-message',
  'Create task from message',
  raftMessageMenuIcon(RaftGlyph.plus),
);

/// Creates a task from [message]: the dialog carries it as the task's source.
Future<void> runMessageTaskAction(
  BuildContext context,
  WorkspaceController w,
  RaftMessage message,
) async {
  await CreateTaskDialog.show(
    context,
    controller: w,
    channelId: message.channelId.isEmpty
        ? (w.channel?.id ?? '')
        : message.channelId,
    sourceMessage: (
      id: message.id,
      senderName: message.author,
      text: message.content,
    ),
  );
}
