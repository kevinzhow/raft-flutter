import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/raft_navigation_history.dart';
import '../data/workspace_controller.dart';
import 'message_task_actions.dart' show taskSurfaceItemFor;
import 'task_content_slot.dart' show taskOpenLocation;

Future<void> openAgentActivityTask(
  BuildContext context,
  WorkspaceController w,
  String channelId,
  int taskNumber,
) async {
  final out = await w.query('/tasks/channel/$channelId/number/$taskNumber');
  final task = out is Map ? out['task'] : null;
  if (task is! Map || !context.mounted) return;
  final row = Map<String, dynamic>.from(task);
  final rowChannel = row['channelId'];
  final itemId = taskSurfaceItemFor(w, row);
  if (rowChannel is! String || itemId == null || itemId.isEmpty) return;
  final wide = !RaftAdaptiveWorkspace.compactOf(context);
  final legacy = row['isLegacy'] == true;
  final next = taskOpenLocation(w, row, false, wide).withQuery({
    if (legacy) 'legacyTask': '$rowChannel:$itemId',
    if (!legacy) 'task': '$rowChannel:$itemId',
  });
  if (!wide) {
    if (w.location.task == null && w.location.legacyTask == null) {
      final base = next.withQuery({'task': null, 'legacyTask': null});
      if (base.uri.query != w.location.uri.query) {
        w.navigation.navigate(base, kind: RaftNavigationKind.replace);
      }
    }
    w.navigation.navigateTask(next);
  } else {
    w.navigation.navigateTask(
      next,
      kind: w.location.panelNavigationKindTo(next),
    );
  }
  w.notifyListeners();
}
