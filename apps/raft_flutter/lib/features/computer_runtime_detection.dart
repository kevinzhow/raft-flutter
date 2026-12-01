import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';

RaftRuntimeDetection? computerRuntimeDetection(
  Map machine,
  String Function(String runtimeId) runtimeLabel,
) {
  final raw = machine['runtimeDetection'];
  if (raw is! Map) return null;
  final status = switch (raw['status']) {
    'pending' => RaftRuntimeDetectionStatus.pending,
    'incomplete' => RaftRuntimeDetectionStatus.incomplete,
    _ => null,
  };
  if (status == null) return null;
  final unfinished = raw['unfinishedRuntimes'];
  return RaftRuntimeDetection(
    status: status,
    unfinishedLabels: [
      if (unfinished is List)
        ...unfinished.whereType<String>().map(runtimeLabel),
    ],
    reason: switch (raw['reason']) {
      'deadline' => RaftRuntimeDetectionReason.deadline,
      'cancelled' => RaftRuntimeDetectionReason.cancelled,
      _ => RaftRuntimeDetectionReason.childFailed,
    },
  );
}

bool canRescanComputerRuntimes(WorkspaceController w, Map machine) {
  final me = w.client.user?.id;
  final creator = machine['creator'];
  return w.can('editMachines') ||
      machine['computerAttachedByCurrentUser'] == true ||
      (me != null && creator is Map && creator['id'] == me);
}

/// `POST /servers/:id/machines/:id/runtimes/rescan`. The daemon answers by
Future<void> rescanComputerRuntimes(
  WorkspaceController w,
  String machineId,
) async {
  final serverId = w.server?.id;
  if (serverId == null) return;
  try {
    await w.command(
      'POST',
      '/servers/$serverId/machines/$machineId/runtimes/rescan',
    );
  } catch (e) {
    if (e is RaftApiException && e.staleScope) return;
    throw RaftRuntimeRescanFailure(
      forbidden: e is RaftApiException && e.status == 403,
    );
  }
}

String? computerSameMachineGroup(Map machine) {
  final group = machine['sameMachineGroup'];
  return group is String && group.isNotEmpty ? group : null;
}
