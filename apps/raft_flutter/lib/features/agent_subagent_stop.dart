// subagent (`POST /agents/:id/subagents/:taskId/interrupt`, API+100): the agent
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart' show RaftApiException;
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import 'private_route_guard.dart' show workspaceAuthority;

enum SubagentStopOutcome { interrupted, notRunning, unsupported }

Future<SubagentStopOutcome> stopSubagent(
  WorkspaceController w,
  String agentId,
  String subagentTaskId,
) async {
  final data = await w.command(
    'POST',
    '/agents/$agentId/subagents/${Uri.encodeComponent(subagentTaskId)}/interrupt',
  );
  final outcome = data is Map ? data['outcome'] : null;
  return switch (outcome) {
    'interrupted' => SubagentStopOutcome.interrupted,
    'unsupported' => SubagentStopOutcome.unsupported,
    _ => SubagentStopOutcome.notRunning,
  };
}

String? _refusalMessage(Object error) => switch (error) {
  RaftApiException(code: 'computer_upgrade_required') =>
    "Upgrade this agent's Computer to stop a single subagent.",
  RaftApiException(code: 'computer_offline') =>
    "This agent's Computer is offline.",
  _ => null,
};

Future<void> stopSubagentWithFeedback(
  BuildContext context,
  WorkspaceController w,
  String agentId,
  String subagentTaskId,
) async {
  final authority = workspaceAuthority(w);
  try {
    final outcome = await stopSubagent(w, agentId, subagentTaskId);
    if (!context.mounted || authority != workspaceAuthority(w)) return;
    switch (outcome) {
      case SubagentStopOutcome.interrupted:
        showRaftToast(
          context,
          'Asked the subagent to stop.',
          tone: RaftToastRecipeTone.success,
        );
      case SubagentStopOutcome.notRunning:
        showRaftToast(
          context,
          "This subagent isn't running.",
          tone: RaftToastRecipeTone.info,
        );
      case SubagentStopOutcome.unsupported:
        showRaftToast(
          context,
          "This subagent can't be stopped on its own.",
          tone: RaftToastRecipeTone.info,
        );
    }
  } catch (error) {
    if (!context.mounted || authority != workspaceAuthority(w)) return;
    final refusal = _refusalMessage(error);
    if (refusal != null) {
      showRaftToast(context, refusal);
      return;
    }
    showRaftToast(
      context,
      "Couldn't stop the subagent.",
      actionLabel: 'Retry',
      onAction: () {
        if (context.mounted) {
          unawaited(
            stopSubagentWithFeedback(context, w, agentId, subagentTaskId),
          );
        }
      },
    );
  }
}
