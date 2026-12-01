import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import 'agent_profile_rules.dart' show canViewAgentPrivateSurfaces;

enum AgentConfigApply { whenIdle, restarted, saved }

AgentConfigApply? agentConfigApplyOf(Object? response) {
  final value = response is Map ? response['configApply'] : null;
  return switch (value) {
    'when_idle' => AgentConfigApply.whenIdle,
    'restarted' => AgentConfigApply.restarted,
    'saved' => AgentConfigApply.saved,
    _ => null,
  };
}

bool canRestartAgentAfterSave({
  required Map agent,
  required String? currentUserId,
  required bool controlAgentRuntime,
  required bool external,
}) =>
    agent['deletedAt'] == null &&
    !external &&
    canViewAgentPrivateSurfaces(agent, currentUserId, controlAgentRuntime);

void announceRuntimeConfigApply(
  BuildContext context, {
  required AgentConfigApply? configApply,
  required bool agentActive,
  required String agentName,
  required bool newSession,
  Future<void> Function(String mode)? restartNow,
}) {
  final whenIdle = configApply == AgentConfigApply.whenIdle;
  if (!whenIdle && !(configApply == AgentConfigApply.saved && agentActive)) {
    return;
  }
  final title = raftFormat(context, "{name}'s settings saved", {
    'name': agentName,
  });
  final description = !whenIdle
      ? 'They apply the next time it starts.'
      : newSession
      ? "It starts a new session when it's next idle."
      : "They apply when it's next idle.";
  showRaftToast(
    context,
    title,
    description: description,
    tone: RaftToastRecipeTone.success,
    actionLabel: restartNow == null ? null : 'Restart now',
    onAction: restartNow == null
        ? null
        : () => unawaited(
            restartNow(newSession ? 'session' : 'restart').catchError((_) {
              if (context.mounted) {
                showRaftToast(
                  context,
                  'Restart failed.',
                  tone: RaftToastRecipeTone.warning,
                );
              }
            }),
          ),
  );
}
