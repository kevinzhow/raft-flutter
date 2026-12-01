// /agents/:id/interrupt-turn`), for a hosted agent and a Computer agent alike.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart' show RaftApiException;
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import 'private_route_guard.dart' show workspaceAuthority;

enum AgentTurnStopOutcome { interrupted, restarted, notRunning }

Future<AgentTurnStopOutcome> stopAgentTurn(
  WorkspaceController w,
  String agentId,
) async {
  final data = await w.command(
    'POST',
    '/agents/${Uri.encodeComponent(agentId)}/interrupt-turn',
  );
  final outcome = data is Map ? data['outcome'] : null;
  return switch (outcome) {
    'interrupted' => AgentTurnStopOutcome.interrupted,
    'restarted' => AgentTurnStopOutcome.restarted,
    _ => AgentTurnStopOutcome.notRunning,
  };
}

String? _refusalMessage(Object error) => switch (error) {
  RaftApiException(code: 'computer_upgrade_required') => "Upgrade this agent's Computer to stop a single turn. You can stop the whole agent instead.",
  RaftApiException(code: 'computer_offline') =>
    "This agent's Computer is offline.",
  _ => null,
};

Future<void> stopAgentTurnWithFeedback(
  BuildContext context,
  WorkspaceController w,
  String agentId,
) async {
  final authority = workspaceAuthority(w);
  try {
    final outcome = await stopAgentTurn(w, agentId);
    if (!context.mounted || authority != workspaceAuthority(w)) return;
    showRaftToast(context, switch (outcome) {
      AgentTurnStopOutcome.interrupted => 'Stopped the current turn.',
      AgentTurnStopOutcome.restarted => 'To stop the turn, the agent was restarted. Its conversation context is kept.',
      AgentTurnStopOutcome.notRunning => 'Nothing was running.',
    }, tone: RaftToastRecipeTone.success);
  } catch (error) {
    if (!context.mounted || authority != workspaceAuthority(w)) return;
    final refusal = _refusalMessage(error);
    if (refusal != null) {
      showRaftToast(context, refusal);
      return;
    }
    showRaftToast(
      context,
      "Couldn't stop the current turn.",
      actionLabel: 'Retry',
      onAction: () {
        if (context.mounted) {
          unawaited(stopAgentTurnWithFeedback(context, w, agentId));
        }
      },
    );
  }
}
