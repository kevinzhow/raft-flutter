// Web v1.71.2 Members › Edit agent (features/members/EditAgentButton.tsx):
// a ghost icon-md pencil on an agent's row, tile or phone row that opens the
// same Edit runtime config dialog as the agent's profile (AgentRuntimeConfigEditor
// › showAgentRuntimeEditor here). It sits beside the row's or tile's button,
// never inside it (no button in a button). With a mouse it shows while the row
// is hovered or holds focus; by touch it is always there.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/user_error.dart';
import '../data/workspace_controller.dart';
import 'agent_profile_rules.dart';
import 'agent_runtime_editor.dart';

/// Web `canEditAgentRuntimeConfig` (utils/agentVisibility.ts): a viewer who
/// may open the Edit runtime config dialog for [agent] here.
bool canEditAgentRuntimeConfig(
  Map<String, dynamic> agent, {
  required String? currentUserId,
  required String? currentServerId,
  required bool editAgents,
}) {
  if (isBoundedPublicAgent(agent, currentServerId)) return false;
  if (agent['deletedAt'] != null || agent['managedByAppInstallId'] != null) {
    return false;
  }
  if (agent['external'] == true || agent['runtime'] == 'external') return false;
  return canViewAgentPrivateSurfaces(agent, currentUserId, editAgents);
}

/// 32px trailing actions track (`COL_ACTIONS w-8`) every Members row and the
/// heading reserve, so the columns line up whether or not a row has Edit agent.
const double memberActionsTrackWidth = 32;

/// Web `EditAgentButton`: a raft-ui ghost icon-md Button with lucide's Pencil.
class EditAgentButton extends StatelessWidget {
  const EditAgentButton({
    super.key,
    required this.controller,
    required this.agent,
    required this.name,
    this.authorized,
    this.onSaved,
  });

  final WorkspaceController controller;
  final Map<String, dynamic> agent;
  final String name;
  final bool Function()? authorized;
  final Future<void> Function()? onSaved;

  @override
  Widget build(BuildContext context) => RaftTapTarget(
    child: RaftButton(
      key: ValueKey('member-edit-${agent['id']}'),
      onPressed: () => unawaited(
        editMemberAgentRuntime(
          context,
          controller: controller,
          agent: agent,
          authorized: authorized,
          onSaved: onSaved,
        ),
      ),
      tooltip: raftText(context, 'Edit agent'),
      semanticLabel: raftFormat(context, 'Edit {name}', {'name': name}),
      uiVariant: RaftButtonVariant.ghost,
      uiSize: RaftButtonSize.iconMd,
      layoutTouchTarget: true,
      expandTouchTarget: false,
      semanticContainer: false,
      child: const RaftIcon(RaftGlyph.pencil, size: 16),
    ),
  );
}

/// The tile's or row's `group/edit` wrapper: draws [button] over [child] at
/// [alignment] (with [padding]); hidden until the wrapper is hovered or holds
/// focus with a mouse, always shown by touch.
class MemberEditOverlay extends StatefulWidget {
  const MemberEditOverlay({
    super.key,
    required this.child,
    required this.button,
    required this.alignment,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final Widget button;
  final Alignment alignment;
  final EdgeInsetsGeometry padding;

  @override
  State<MemberEditOverlay> createState() => _MemberEditOverlayState();
}

class _MemberEditOverlayState extends State<MemberEditOverlay> {
  bool _hovered = false, _focused = false;

  @override
  Widget build(BuildContext context) {
    final show = RaftInteraction.of(context).touch || _hovered || _focused;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Focus(
        canRequestFocus: false,
        onFocusChange: (focused) => setState(() => _focused = focused),
        child: Stack(
          children: [
            widget.child,
            Positioned.fill(
              child: IgnorePointer(
                ignoring: !show,
                child: Align(
                  alignment: widget.alignment,
                  child: Padding(
                    padding: widget.padding,
                    child: Opacity(
                      opacity: show ? 1 : 0,
                      alwaysIncludeSemantics: true,
                      child: widget.button,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Web `useMemberActions` Edit agent: reads the agent fresh, opens the Edit
/// runtime config dialog, and presents the confirmation it returns (a runtime
/// switch on a running agent), the same the profile's pencil does.
Future<void> editMemberAgentRuntime(
  BuildContext context, {
  required WorkspaceController controller,
  required Map<String, dynamic> agent,
  bool Function()? authorized,
  Future<void> Function()? onSaved,
}) async {
  final id = agent['id'];
  if (id is! String || !(authorized?.call() ?? true)) return;
  Map<String, dynamic> fresh;
  try {
    final result = await RaftClient.runFresh(
      () => controller.query('/agents/$id'),
    );
    if (!context.mounted || !(authorized?.call() ?? true)) return;
    if (result is! Map || result['id'] != id || result['deletedAt'] != null) {
      throw const RaftApiException('Agent unavailable');
    }
    fresh = Map<String, dynamic>.from(result);
  } catch (failure) {
    if (staleWorkspaceFailure(failure)) return;
    if (context.mounted) {
      showRaftToast(
        context,
        userErrorText(
          failure,
          fallback: raftGenericErrorText,
          where: 'agent editor',
        ),
      );
    }
    return;
  }
  final machineId = fresh['machineId'];
  final confirm = await showAgentRuntimeEditor(
    context,
    controller: controller,
    agent: fresh,
    machine: machineId is String
        ? controller.entityDirectory.computer(machineId)
        : null,
    authorized: authorized,
    onSaved: onSaved,
  );
  if (confirm == null || !context.mounted || !(authorized?.call() ?? true)) {
    return;
  }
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
        if (authorized?.call() ?? true) await confirm.operation();
      },
    ),
  );
}
