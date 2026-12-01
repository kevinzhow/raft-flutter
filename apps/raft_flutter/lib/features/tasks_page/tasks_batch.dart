import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/workspace_controller.dart';
import '../task_v2_mode.dart' show directTaskConversationChannelId;
import 'tasks_page_store.dart';

@immutable
class TaskAssigneeRef {
  const TaskAssigneeRef(this.type, this.id);

  final String type, id;

  @override
  bool operator ==(Object other) =>
      other is TaskAssigneeRef && other.type == type && other.id == id;

  @override
  int get hashCode => Object.hash(type, id);
}

@immutable
sealed class BatchAction {
  const BatchAction();
}

class BatchStatus extends BatchAction {
  const BatchStatus(this.status);
  final String status;

  @override
  bool operator ==(Object other) =>
      other is BatchStatus && other.status == status;

  @override
  int get hashCode => Object.hash(BatchStatus, status);
}

class BatchAssignee extends BatchAction {
  const BatchAssignee(this.assignee);
  final TaskAssigneeRef? assignee;

  @override
  bool operator ==(Object other) =>
      other is BatchAssignee && other.assignee == assignee;

  @override
  int get hashCode => Object.hash(BatchAssignee, assignee);
}

class BatchFollow extends BatchAction {
  const BatchFollow();

  @override
  bool operator ==(Object other) => other is BatchFollow;

  @override
  int get hashCode => (BatchFollow).hashCode;
}

class BatchDelete extends BatchAction {
  const BatchDelete();

  @override
  bool operator ==(Object other) => other is BatchDelete;

  @override
  int get hashCode => (BatchDelete).hashCode;
}

@immutable
class BatchViewer {
  const BatchViewer({
    required this.userId,
    required this.canAssign,
    required this.canDeleteAny,
  });

  factory BatchViewer.of(WorkspaceController c) => BatchViewer(
    userId: c.client.user?.id,
    canAssign: c.can('assignTasks') || c.server?.string('role') == 'guest',
    canDeleteAny: c.can('deleteAnyTask'),
  );

  final String? userId;

  final bool canAssign;

  final bool canDeleteAny;
}

@immutable
class BatchOutcome {
  const BatchOutcome({
    required this.done,
    required this.skipped,
    this.failedIds = const [],
    this.firstError,
  });

  final int done;

  final int skipped;

  final List<String> failedIds;

  final Object? firstError;

  @override
  bool operator ==(Object other) =>
      other is BatchOutcome &&
      other.done == done &&
      other.skipped == skipped &&
      listEquals(other.failedIds, failedIds);

  @override
  int get hashCode => Object.hash(done, skipped, Object.hashAll(failedIds));
}

bool _truthy(Object? v) => v != null && v != false && v != '';

bool canApplyBatchAction(
  BatchAction action,
  Map<String, dynamic> task,
  BatchViewer viewer,
) {
  if (_truthy(task['isLegacy'])) return false;
  final writable = !_truthy(task['readOnlyReason']);
  switch (action) {
    case BatchFollow():
      return true;
    case BatchStatus(:final status):
      if (status == 'in_progress' &&
          task['status'] == 'todo' &&
          !_truthy(task['claimedById'])) {
        return false;
      }
      return writable;
    case BatchAssignee():
      return viewer.canAssign && task['status'] != 'done' && writable;
    case BatchDelete():
      final creator =
          viewer.userId != null &&
          task['createdByType'] == 'user' &&
          task['createdById'] == viewer.userId;
      return writable && (creator || viewer.canDeleteAny);
  }
}

bool isBatchNoop(BatchAction action, Map<String, dynamic> task) =>
    switch (action) {
      BatchStatus(:final status) => task['status'] == status,
      BatchAssignee(assignee: null) => !_truthy(task['claimedById']),
      BatchAssignee(:final assignee?) =>
        task['claimedByType'] == assignee.type &&
            task['claimedById'] == assignee.id,
      _ => false,
    };

Future<void> Function(BatchAction, Map<String, dynamic>) taskBatchPerformer(
  WorkspaceController controller,
  TasksPageStore store,
) => taskBatchWriter(
  store,
  (method, path, {data}) => controller.client.request(method, path, data: data),
);

typedef TaskBatchRequest = Future<dynamic> Function(
  String method,
  String path, {
  dynamic data,
});

Future<void> Function(BatchAction, Map<String, dynamic>) taskBatchWriter(
  TasksPageStore store,
  TaskBatchRequest request,
) {
  void apply(dynamic data) {
    if (data is Map && data['task'] is Map) {
      store.applyWritten(Map<String, dynamic>.from(data['task'] as Map));
    }
  }

  return (action, task) async {
    final id = Uri.encodeComponent('${task['id']}');
    switch (action) {
      case BatchStatus(:final status):
        apply(
          await request('PATCH', '/tasks/$id/status', data: {'status': status}),
        );
      case BatchAssignee(:final assignee):
        apply(
          await request(
            'PATCH',
            '/tasks/$id/assignee',
            data: {
              'assignee': assignee == null
                  ? null
                  : {'type': assignee.type, 'id': assignee.id},
            },
          ),
        );
      case BatchFollow():
        var channelId = directTaskConversationChannelId(task);
        if (channelId == null) {
          final data = await request('POST', '/tasks/$id/conversation');
          final created = data is Map ? data['conversationChannelId'] : null;
          if (created is! String || created.isEmpty) {
            throw StateError(
              'Task conversation creation did not return a channel id',
            );
          }
          channelId = created;
        }
        await request(
          'POST',
          '/channels/threads/follow',
          data: {'threadChannelId': channelId},
        );
        store.patchRow('${task['id']}', {'conversationFollowed': true});
      case BatchDelete():
        await request('DELETE', '/tasks/$id');
        store.removeTask('${task['id']}');
    }
  };
}

const batchConcurrency = 4;

Future<BatchOutcome> runTaskBatch(
  BatchAction action,
  List<Map<String, dynamic>> tasks,
  BatchViewer viewer, {
  required Future<void> Function(BatchAction action, Map<String, dynamic> task)
  perform,
  Future<void> Function()? afterFollow,
}) async {
  final permitted = [
    for (final task in tasks)
      if (canApplyBatchAction(action, task, viewer)) task,
  ];
  var done = 0;
  var next = 0;
  final failedIds = <String>[];
  Object? firstError;
  Future<void> worker() async {
    while (next < permitted.length) {
      final task = permitted[next++];
      if (isBatchNoop(action, task)) {
        done += 1;
        continue;
      }
      try {
        await perform(action, task);
        done += 1;
      } catch (error) {
        firstError ??= error;
        failedIds.add('${task['id']}');
      }
    }
  }

  await Future.wait([
    for (var i = 0; i < batchConcurrency && i < permitted.length; i++) worker(),
  ]);
  if (action is BatchFollow && done > 0 && afterFollow != null) {
    unawaited(afterFollow().catchError((Object _) {}));
  }
  return BatchOutcome(
    done: done,
    skipped: tasks.length - permitted.length + failedIds.length,
    failedIds: failedIds,
    firstError: firstError,
  );
}
