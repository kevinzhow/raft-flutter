import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/failed_turn_store.dart';
import '../data/raft_location.dart';
import '../data/runtime_auth.dart';
import '../data/user_error.dart';
import '../data/workspace_controller.dart';
import 'agent_runtime_editor.dart';
import 'agent_profile_rules.dart';
import 'computer_runtime_sign_in_dialog.dart';
import 'computer_runtime_sign_in_notice.dart';
import 'failed_turn_copy.dart';
import 'failed_turn_line.dart';
import 'failed_turn_messages.dart';
import 'icu_message.dart';

Future<void> runFailedTurnAction(
  BuildContext context,
  WorkspaceController w,
  FailedTurnStore store,
  FailedTurnRow row,
  FailedTurnAction? action,
) async {
  final n = row.notice;
  final authority = (w.client.origin, w.client.user?.id, w.server?.id);
  bool current() =>
      context.mounted &&
      authority == (w.client.origin, w.client.user?.id, w.server?.id);
  try {
    if (action == FailedTurnAction.retry) {
      if (!n.canRetry || store.isRetrying(n.turnId)) return;
      final refusal = await store.retry(n);
      if (!context.mounted || !current()) return;
      final key = switch (refusal) {
        FailedTurnRetryRefusal.computerOffline => 'toast.computerOffline',
        FailedTurnRetryRefusal.rateLimited => 'toast.rateLimited',
        _ => null,
      };
      if (key != null) {
        showRaftToast(
          context,
          icuText(context, failedTurnMessages[key]!, {'agent': row.agent.name}),
        );
      }
      return;
    }
    if (!n.canManage) return;
    if (action == null) {
      w.openProfile(RaftProfileKind.agent, n.agentId, agentTab: 'activity');
      return;
    }
    Map<String, dynamic>? loadedAgent;
    bool authorized() =>
        current() &&
        (w.can('editAgents') ||
            (loadedAgent != null &&
                agentCreatorIsCurrentUser(loadedAgent, w.client.user?.id)) ||
            w.services.entityDirectory.authorAgents.any(
              (a) =>
                  a['id'] == n.agentId &&
                  agentCreatorIsCurrentUser(a, w.client.user?.id),
            ));
    if (action == FailedTurnAction.resetSession) {
      await showRaftDialog<void>(
        context: context,
        builder: (_) => RaftResetAgentDialog(
          agentName: row.agent.name,
          canFullReset: false,
          initialMode: 'session',
          onConfirm: (mode) async {
            if (!context.mounted || !current()) return;
            await w.command(
              'POST',
              '/agents/${Uri.encodeComponent(n.agentId)}/reset',
              data: {'mode': mode},
            );
          },
        ),
      );
      return;
    }
    final data = await RaftClient.runFresh(
      () => w.query('/agents/${Uri.encodeComponent(n.agentId)}'),
    );
    if (!context.mounted ||
        !current() ||
        data is! Map ||
        data['id'] != n.agentId ||
        data['deletedAt'] != null) {
      return;
    }
    final agent = Map<String, dynamic>.from(data);
    loadedAgent = agent;
    if (action == FailedTurnAction.signIn) {
      final machine = agent['machineId'];
      final runtimeId = '${agent['runtime'] ?? ''}';
      final runtime = signInRuntimeFor(runtimeId);
      if (machine is String && runtime != null) {
        final client = runtimeAuthClientOf(w);
        final view = await client
            .read(n.serverId, machine)
            .then<RuntimeAuthView?>((value) => value)
            .catchError((Object error) {
              if (staleWorkspaceFailure(error)) throw error;
              return null;
            });
        if (!context.mounted || !current()) return;
        if (view != null &&
            view.canActNow &&
            view.supports(runtime) &&
            view.statusOf(runtime)?.loggedOut == true) {
          await showComputerRuntimeSignInDialog(
            context,
            controller: w,
            client: client,
            serverId: n.serverId,
            machineId: machine,
            runtimeId: runtimeId,
            runtime: runtime,
          );
          client.invalidate(n.serverId, machine);
          return;
        }
      }
    }
    if (!authorized()) {
      if (current()) showRaftToast(context, raftGenericErrorText);
      return;
    }
    final confirm = await showAgentRuntimeEditor(
      context,
      controller: w,
      agent: agent,
      authorized: authorized,
    );
    if (confirm == null || !context.mounted || !current()) return;
    await showRaftDialog<bool>(
      context: context,
      builder: (_) => RaftConfirmDialog(
        title: confirm.title,
        message: confirm.message,
        confirmLabel: confirm.confirmLabel,
        cancelLabel: confirm.cancelLabel,
        loadingLabel: confirm.loadingLabel,
        confirmVariant: confirm.variant,
        onConfirm: () async {
          if (authorized()) await confirm.operation();
        },
      ),
    );
  } catch (error) {
    if (staleWorkspaceFailure(error)) return;
    if (context.mounted && current()) {
      showRaftToast(
        context,
        userErrorText(
          error,
          fallback: raftGenericErrorText,
          where: 'failed turn action',
        ),
      );
    }
  }
}
