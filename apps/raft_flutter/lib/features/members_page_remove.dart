import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import 'member_removal_impact.dart';

/// `RemoveMemberConfirmDialog` (Web v1.71.2 HumanProfileActions.tsx): reads
/// removal impact when opened; while the member is Attached by of live
/// Computers here, lists them (can't be reconnected) and switches confirm to
/// "Disconnect these computers and remove", passing their IDs on confirm and
/// reloading the impact on 409 `member_has_computer`.
class RemoveMemberDialog extends StatefulWidget {
  const RemoveMemberDialog({
    super.key,
    required this.workspace,
    required this.serverId,
    required this.memberId,
    required this.name,
    required this.onConfirm,
  });

  final WorkspaceController workspace;
  final String serverId, memberId, name;
  final Future<void> Function(List<String> revokeComputerIds) onConfirm;

  @override
  State<RemoveMemberDialog> createState() => _RemoveMemberDialogState();
}

class _RemoveMemberDialogState extends State<RemoveMemberDialog> {
  final _enabled = ValueNotifier(false);
  late final MemberRemovalImpactRead _read;

  @override
  void initState() {
    super.initState();
    _read = MemberRemovalImpactRead(widget.workspace, _syncEnabled)
      ..sync(widget.serverId, widget.memberId);
  }

  void _syncEnabled() {
    if (!mounted) return;
    _enabled.value = _read.kind != MemberRemovalImpactKind.loading;
    setState(() {});
  }

  @override
  void dispose() {
    _read.sync(null, null, skip: true);
    _enabled.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final blocking = _read.blockingComputers;
    return RaftConfirmDialog(
      surfaceKey: const ValueKey('agent-dialog'),
      confirmKey: const ValueKey('human-remove-member-confirm'),
      cssTitle: true,
      title: raftText(context, 'Remove member'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RaftCssText(
            raftFormat(
              context,
              '{name} will be removed from every channel on this server. Their past messages will remain in history.',
              {'name': widget.name},
            ),
          ),
          MemberRemovalImpactNote(
            read: _read,
            memberName: widget.name,
            disconnectsOnConfirm: true,
          ),
        ],
      ),
      confirmLabel: raftText(
        context,
        blocking.isNotEmpty
            ? 'Disconnect these computers and remove'
            : 'Remove',
      ),
      loadingLabel: raftText(context, 'Removing…'),
      confirmEnabled: _enabled,
      onConfirm: () => refreshOnMemberHasComputer(
        () => widget.onConfirm([for (final c in blocking) c.id]),
        _read.reload,
      ),
    );
  }
}

/// `LeaveServerConfirmDialog` (Web v1.71.2 DangerZoneSection.tsx): reads the
/// current member's removal impact (skipped for Guests); while Attached by of
/// live Computers here, lists each with a "Delete computer" link and disables
/// Leave; shows handed-over Computers warning (non-blocking) and refreshes on
/// 409 `member_has_computer`.
class LeaveServerConfirmDialog extends StatefulWidget {
  const LeaveServerConfirmDialog({
    super.key,
    required this.workspace,
    required this.serverId,
    required this.serverName,
    required this.isGuest,
    required this.onConfirm,
    this.onOpenComputer,
  });

  final WorkspaceController workspace;
  final String serverId, serverName;
  final bool isGuest;
  final Future<void> Function() onConfirm;
  final ValueChanged<String>? onOpenComputer;

  @override
  State<LeaveServerConfirmDialog> createState() =>
      _LeaveServerConfirmDialogState();
}

class _LeaveServerConfirmDialogState extends State<LeaveServerConfirmDialog> {
  late final ValueNotifier<bool> _enabled;
  late final MemberRemovalImpactRead _read;

  @override
  void initState() {
    super.initState();
    final memberId = widget.isGuest ? null : widget.workspace.client.user?.id;
    _read = MemberRemovalImpactRead(widget.workspace, _syncEnabled)
      ..sync(widget.serverId, memberId, skip: widget.isGuest);
    _enabled = ValueNotifier(_read.kind != MemberRemovalImpactKind.loading);
  }

  void _syncEnabled() {
    if (!mounted) return;
    _enabled.value =
        _read.kind != MemberRemovalImpactKind.loading &&
        _read.blockingComputers.isEmpty;
    setState(() {});
  }

  @override
  void dispose() {
    _read.sync(null, null, skip: true);
    _enabled.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RaftConfirmDialog(
    surfaceKey: const ValueKey('server-danger-dialog'),
    confirmKey: const Key('server-leave-confirm-button'),
    title: 'Leave server',
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RaftCssText(
          raftFormat(
            context,
            "You'll lose access to {serverName} and all of its channels. You can be re-invited later.",
            {'serverName': widget.serverName},
          ),
        ),
        MemberRemovalImpactNote(
          read: _read,
          banner: true,
          onOpenComputer: widget.onOpenComputer == null
              ? null
              : (machineId) {
                  Navigator.of(context).pop();
                  widget.onOpenComputer!(machineId);
                },
        ),
        HandedOverComputersNote(read: _read),
      ],
    ),
    confirmLabel: 'Leave',
    cancelLabel: 'Cancel',
    loadingLabel: 'Leaving…',
    confirmVariant: RaftButtonRecipeVariant.warning,
    confirmEnabled: _enabled,
    onConfirm: () => refreshOnMemberHasComputer(widget.onConfirm, _read.reload),
  );
}
