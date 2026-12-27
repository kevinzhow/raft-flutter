// Add Computer flow for the Computers rail `+`: registration, connection
// watch and naming requests behind raft_ui RaftAddComputerDialog (the port of
// Web AddMachineDialog.tsx + ComputerCommandGuide.tsx).
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/cause_notice.dart';
import '../data/user_error.dart';
import '../data/workspace_controller.dart';
import '../data/workspace_entity_directory.dart';
import 'account_security_answer.dart' show secondFactorDateTime;
import 'computer_connection_match.dart';
import 'computer_pairing.dart';
import 'computer_setup_commands.dart';
import 'second_factor_step_up.dart';

/// Opens the Add Computer flow the Web mounts from the Computers rail `+`.
Future<void> showAddComputerDialog(
  BuildContext context,
  WorkspaceController w, {
  ValueChanged<String>? onOpenComputer,
  String deployment = const String.fromEnvironment(
    'RAFT_DEPLOYMENT_ENV',
    defaultValue: 'production',
  ),
}) => RaftAddComputerDialog.show(
  context,
  (_) => AddComputerDialog(
    controller: w,
    deployment: deployment,
    onOpenComputer: onOpenComputer,
  ),
);

class AddComputerDialog extends StatefulWidget {
  const AddComputerDialog({
    super.key,
    required this.controller,
    this.deployment = 'production',
    this.onOpenComputer,
  });
  final ValueChanged<String>? onOpenComputer;
  final WorkspaceController controller;
  final String deployment;
  @override
  State<AddComputerDialog> createState() => _AddComputerDialogState();
}

class _AddComputerDialogState extends State<AddComputerDialog> {
  WorkspaceController get w => widget.controller;
  Map<String, dynamic>? connected;
  List<Map<String, dynamic>> baseline = const [];
  bool requiresConfirmation = false, retired = false, canceled = false;
  bool answeringPairing = false;
  ComputerPairing? pairing;
  final pairingFailure = CauseNotice();
  final _pairingActions = GlobalKey();
  RaftForegroundPeriodic? poll;
  late final Object openedAuthority;
  Object get authority => (
    w.client.origin,
    w.client.authenticationGeneration,
    w.client.generation,
    w.client.user?.id,
    w.client.serverId,
    w.server?.id,
    w.server?.string('role'),
    w.can('registerMachines'),
  );
  bool get current =>
      mounted &&
      !retired &&
      !canceled &&
      w.can('registerMachines') &&
      openedAuthority == authority;

  @override
  void initState() {
    super.initState();
    openedAuthority = authority;
    _freezeBaseline();
    w.addListener(_workspaceChanged);
    w.services.entityDirectory.addListener(_directoryChanged);
    final server = w.server;
    if (server != null &&
        current &&
        w.client.signedIn &&
        _commands(false)?.installAndSetup != null) {
      final flow = ComputerPairing(w.client, server.id, accepts: () => current);
      pairing = flow;
      flow.addListener(_pairingChanged);
      unawaited(flow.start());
    }
  }

  @override
  void dispose() {
    pairing?.removeListener(_pairingChanged);
    pairing?.dispose();
    poll?.dispose();
    w.removeListener(_workspaceChanged);
    w.services.entityDirectory.removeListener(_directoryChanged);
    super.dispose();
  }

  void _workspaceChanged() {
    if (retired || openedAuthority == authority) return;
    retired = true;
    pairing?.close();
    poll?.dispose();
    poll = null;
    final route = ModalRoute.of(context);
    if (route?.isActive == true) route!.navigator?.removeRoute(route);
  }

  /// Watch the accepted directory, including an event accepted while the
  /// registration HTTP response was still pending.
  void _directoryChanged() {
    if (!current || pairing?.review != null) return;
    final rows = w.services.entityDirectory.rows(WorkspaceEntityKind.computers);
    if (connected case final selected?) {
      // Latch identity, not a snapshot of a partially hydrated online row.
      final latest = rows
          .where((row) => row['id'] == selected['id'])
          .firstOrNull;
      if (latest != null && !mapEquals(latest, selected)) {
        setState(() => connected = Map<String, dynamic>.from(latest));
      }
      _watchDetails();
      return;
    }
    final match = resolveComputerConnectionMatch(rows, '', baseline);
    if (match == null) return;
    setState(() {
      connected = Map<String, dynamic>.from(match.machine);
      requiresConfirmation = match.requiresConfirmation;
    });
    pairing?.close();
    _watchDetails();
  }

  void _pairingChanged() {
    if (!current) return;
    setState(() {});
    _directoryChanged();
  }

  Future<void> _answerPairing(
    ComputerPairingReview review,
    bool approve,
  ) async {
    final flow = pairing;
    if (!current || answeringPairing || flow == null) return;
    setState(() {
      pairingFailure.clear();
      answeringPairing = true;
    });
    try {
      Future<void> answer() async {
        if (current) await flow.answer(review, approve: approve);
      }

      if (approve) {
        await withSecondFactorStepUp(context, w.client, answer);
      } else {
        await answer();
      }
    } on SecondFactorStepUpCancelled {
      // The request can still be reviewed until the coordinator expires it.
    } catch (_) {
      if (mounted && current) {
        pairingFailure.raise(
          approve
              ? 'Device login could not be approved.'
              : raftTextZh(
                  context,
                  "Device login could not be denied.",
                  "无法拒绝这次设备登录。",
                ),
          whileTrue: () => flow.review?.sameRequest(review) ?? false,
        );
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final actions = _pairingActions.currentContext;
          if (!current || !pairingFailure.isActive || actions == null) return;
          unawaited(
            Scrollable.ensureVisible(
              actions,
              alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
            ),
          );
        });
        flow.readStatus();
      }
    } finally {
      if (mounted) setState(() => answeringPairing = false);
    }
  }

  bool get _detailsPending =>
      connected == null ||
      '${connected!['hostname'] ?? ''}'.trim().isEmpty ||
      '${connected!['os'] ?? ''}'.trim().isEmpty;

  void _watchDetails() {
    if (!_detailsPending) {
      poll?.dispose();
      poll = null;
    }
  }

  void _recoverConnection() {
    if (!current || (connected != null && !_detailsPending)) return;
    unawaited(
      w.services.entityDirectory.refresh(WorkspaceEntityKind.computers),
    );
  }

  /// Freeze the baseline when the dialog opens, before the command can cause
  /// a socket update: Web's `useComputerConnectionWatch` snapshots during the
  /// render that starts the attempt so the new row cannot poison it. Nothing
  /// is registered on the server until a computer actually connects.
  void _freezeBaseline() {
    baseline = [
      for (final row in w.services.entityDirectory.rows(
        WorkspaceEntityKind.computers,
      ))
        Map<String, dynamic>.from(row),
    ];
    // Dropped-event fallback: Web reloads machines every 3 s while waiting.
    poll = RaftForegroundPeriodic(
      const Duration(seconds: 3),
      _recoverConnection,
    );
  }

  Future<void> cancel() async {
    if (!mounted || retired || openedAuthority != authority) return;
    canceled = true;
    pairing?.close();
    poll?.dispose();
    poll = null;
  }

  Future<void> done(String name) async {
    if (!current) return;
    final id = connected?['id'] as String?;
    final serverId = w.server!.id;
    if (id != null && name.isNotEmpty && name != connected?['name']) {
      try {
        await w.command(
          'PATCH',
          '/servers/$serverId/machines/$id',
          data: {'name': name},
        );
      } catch (error) {
        throw RaftComputerActionError(
          userErrorText(error, fallback: 'Could not save computer name.'),
        );
      }
    }
    if (!current) return;
    unawaited(
      w.services.entityDirectory.refresh(
        WorkspaceEntityKind.computers,
        force: true,
      ),
    );
    // Web `nav.toMachine(machineId)` after Done.
    if (id != null) widget.onOpenComputer?.call(id);
  }

  ComputerCommands? _commands(bool windows) => ComputerCommands.build(
    slug: w.server?.string('slug') ?? '',
    serverUrl: w.client.origin,
    deployment: widget.deployment,
    windows: windows,
    pairingId: pairing?.commandId,
  );

  @override
  Widget build(BuildContext context) {
    final attached = pairing?.alreadyAttached;
    return RaftAddComputerDialog(
      commandsFor: (windows) {
        final c = _commands(windows);
        return c == null ? null : (c.install, c.setup);
      },
      installAndSetupFor: (windows) => _commands(windows)?.installAndSetup,
      setupNotice: pairing?.conflict == true
          ? const RaftBanner(
              status: RaftBannerRecipeStatus.warning,
              description: 'This command was used more than once, so it can’t be approved here. Copy the new command below.',
            )
          : null,
      setupOutcome: pairing?.approvedMigration != null
          ? RaftBanner(
              status: RaftBannerRecipeStatus.success,
              description: raftFormat(
                context,
                pairing!.approvedMigration!
                    ? 'The computer can now move its old connection to {server} over. It shows up here once it connects.'
                    : 'The computer will be added to {server}. It shows up here once it connects.',
                {'server': w.server?.string('name') ?? ''},
              ),
            )
          : null,
      setupReview: switch (pairing?.review) {
        final review? => _buildPairingReview(context, review),
        null => null,
      },
      setupReviewTitle: pairing?.review?.migrates == true
          ? raftTextZh(
              context,
              "Move this computer to Raft Computer",
              "把这台计算机迁移到 Raft Computer",
            )
          : raftTextZh(
              context,
              "Add this computer to a server",
              "把这台计算机添加到服务器",
            ),
      setupReviewBusy: answeringPairing,
      alreadyAttached: attached == null
          ? null
          : RaftAddComputerAlreadyAttached(machineName: attached.name),
      alreadyDone: () async {
        if (!current) return;
        pairing?.close(cancel: false);
        poll?.dispose();
        poll = null;
        if (attached?.id case final id?) widget.onOpenComputer?.call(id);
      },
      cancel: cancel,
      done: done,
      connected: connected == null
          ? null
          : RaftAddComputerConnection(
              hostname: '${connected!['hostname'] ?? ''}',
              os: connected!['os'] as String?,
              requiresConfirmation: requiresConfirmation,
            ),
    );
  }

  Widget _buildPairingReview(
    BuildContext context,
    ComputerPairingReview review,
  ) {
    final server = w.server;
    final serverName = server?.string('name') ?? '';
    final serverSlug = server?.string('slug') ?? '';
    return Column(
      key: const ValueKey('add-computer-pairing-review'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RaftBanner(
          status: RaftBannerRecipeStatus.warning,
          description: review.migrates
              ? raftTextZh(
                  context,
                  "Approve only if you started this yourself on that computer in the last few minutes. If someone sent you this code or a link to this page, or asked you to approve it, deny it: approving lets their computer take over an old Raft connection on the server you pick, yours or another member's.",
                  "只有你本人在几分钟内在那台计算机上发起了这次请求，才批准。如果是别人发给你这个代码或这个页面的链接，或者请你帮忙批准，请拒绝：批准后对方的计算机可以接管所选服务器上的一个旧 Raft 连接，可以是你的，也可以是其他成员的。",
                )
              : raftTextZh(
                  context,
                  "Approve only if you started this yourself on that computer in the last few minutes. If someone sent you this code or a link to this page, or asked you to approve it, deny it: approving adds their computer to the server you pick.",
                  "只有你本人在几分钟内在那台计算机上发起了这次请求，才批准。如果是别人发给你这个代码或这个页面的链接，或者请你帮忙批准，请拒绝：批准后对方的计算机会被添加到你选的服务器。",
                ),
        ),
        const SizedBox(height: RaftSpace.x4),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: RaftSpace.x3,
          children: [
            RaftKeyValueRow(
              label: raftText(context, 'Computer'),
              value:
                  review.computer ??
                  raftTextKeyed(
                    context,
                    'Not given',
                    'pages.deviceLogin.programNotGiven',
                    simplifiedChinese: '未提供',
                  ),
            ),
            if (review.platform.isNotEmpty)
              RaftKeyValueRow(
                label: raftText(context, 'OS'),
                value: review.platform,
              ),
            RaftKeyValueRow(
              label: raftText(context, 'Server'),
              value: '$serverName /$serverSlug'.trim(),
            ),
            RaftKeyValueRow(
              label: raftTextKeyed(
                context,
                'Code',
                'pages.deviceLogin.codeLabel',
              ),
              value: review.code,
              mono: true,
            ),
            if (review.clientName case final program?)
              RaftKeyValueRow(
                label: raftTextZh(context, "Program", "程序"),
                value: program,
              ),
            if (review.source case final source?)
              RaftKeyValueRow(
                label: raftTextKeyed(
                  context,
                  'From',
                  'pages.deviceLogin.fromLabel',
                  simplifiedChinese: '来自',
                ),
                value: source,
              ),
            RaftKeyValueRow(
              label: raftTextZh(context, "Started at", "发起时间"),
              value: secondFactorDateTime(
                context,
                w.client,
                review.requestedAt,
              ),
            ),
          ],
        ),
        const SizedBox(height: RaftSpace.x4),
        Column(
          key: _pairingActions,
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: RaftSpace.x4,
          children: [
            if (pairingFailure.message case final failure?)
              RaftBanner(
                status: RaftBannerRecipeStatus.warning,
                description: failure,
              ),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: RaftSpace.x3,
              runSpacing: RaftSpace.x2,
              children: [
                RaftButton(
                  key: const ValueKey('add-computer-pairing-deny'),
                  label: 'Deny',
                  uiVariant: RaftButtonVariant.ghost,
                  disabled: answeringPairing,
                  onPressed: () => _answerPairing(review, false),
                ),
                RaftButton(
                  key: const ValueKey('add-computer-pairing-approve'),
                  label: review.migrates
                      ? raftTextZh(context, "Move it over", "迁移过来")
                      : raftTextZh(context, "Add to server", "添加到服务器"),
                  uiVariant: RaftButtonVariant.primary,
                  disabled: answeringPairing,
                  onPressed: () => _answerPairing(review, true),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
