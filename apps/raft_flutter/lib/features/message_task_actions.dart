// message) and never converted: POST /tasks/convert-message answers 409
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/feature_flag_client_facts.dart';
import '../data/message_feature_flags.dart';
import '../data/server_error_code.dart';
import '../data/workspace_controller.dart';
import 'create_task_dialog.dart';
import 'task_v2_mode.dart';

const taskV2ConversationsFlag = RaftFeatureFlags.taskV2Conversations;

class TaskV2ConversationsFlag implements Listenable {
  TaskV2ConversationsFlag._(this.w);
  final _listeners = <VoidCallback>[];

  @override
  void addListener(VoidCallback listener) => _listeners.add(listener);

  @override
  void removeListener(VoidCallback listener) => _listeners.remove(listener);

  void notifyListeners() {
    for (final listener in [..._listeners]) {
      listener();
    }
  }

  static final _flags = Expando<TaskV2ConversationsFlag>('task v2 flag');
  static TaskV2ConversationsFlag of(WorkspaceController w) {
    final source = w.presentationSource ?? w;
    return _flags[source] ??= TaskV2ConversationsFlag._(source);
  }

  final WorkspaceController w;
  String? _scope, _requested;
  bool _enabled = false;

  String get _current =>
      '${w.client.origin}|${w.client.generation}|${w.client.user?.id}|'
      '${w.client.serverId}';

  bool get enabled => _scope == _current && _enabled;

  Future<bool> ensure() async {
    final scope = _current;
    if (_scope != scope) {
      final before = enabled;
      _enabled = false;
      await _evaluate(scope);
      if (_current != scope) return enabled;
      _scope = scope;
      if (enabled != before) notifyListeners();
    }
    return enabled;
  }

  void markEnabled() {
    final before = enabled;
    _scope = _current;
    _enabled = true;
    if (!before) notifyListeners();
  }

  Future<void> _evaluate(String scope) async {
    final serverId = w.client.serverId;
    if (serverId == null || _requested == scope) return;
    _requested = scope;
    try {
      final flags = await MessageFeatureFlags.of(w.client).evaluate();
      if (_current != scope) return;
      _enabled = flags.contains(taskV2ConversationsFlag);
    } finally {
      if (_requested == scope) _requested = null;
    }
  }
}

String? taskSurfaceItemFor(WorkspaceController w, Map<String, dynamic> row) =>
    taskSurfaceItemId(row, TaskV2ConversationsFlag.of(w).enabled);

/// with task v2, else "Convert to task".
RaftMessageContextMenuItem messageTaskMenuItem(
  WorkspaceController w,
  RaftMessageContextMenuItem Function(String, String, Widget) item,
) => TaskV2ConversationsFlag.of(w).enabled
    ? item(
        'task-from-message',
        'Create task from message',
        raftMessageMenuIcon(RaftGlyph.plus),
      )
    : item(
        'task',
        'Convert to task',
        raftMessageMenuIcon(RaftGlyph.clipboardCheck),
      );

Future<void> runMessageTaskAction(
  BuildContext context,
  WorkspaceController w,
  RaftMessage message,
  String choice,
) async {
  if (choice == 'task' && !await TaskV2ConversationsFlag.of(w).ensure()) {
    try {
      await w.command(
        'POST',
        '/tasks/convert-message',
        data: {'messageId': message.id},
      );
      return;
    } catch (e) {
      if (serverErrorCode(e) != 'task_v2_use_create' || !context.mounted) {
        rethrow;
      }
      TaskV2ConversationsFlag.of(w).markEnabled();
    }
  }
  if (!context.mounted) return;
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
