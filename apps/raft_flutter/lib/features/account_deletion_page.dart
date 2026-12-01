import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import 'account_deletion_checklist.dart';
import 'account_deletion_flow.dart';
import 'account_deletion_verify.dart';
import 'account_security_answer.dart';

class AccountDeletionPage extends StatefulWidget {
  const AccountDeletionPage({
    super.key,
    required this.controller,
    this.moveAgentId,
    this.onMoveConsumed,
    this.onOpenServerSettings,
    this.onMoveElsewhere,
    this.onSignOut,
  });
  final WorkspaceController controller;

  final String? moveAgentId;

  final VoidCallback? onMoveConsumed;

  final void Function(AccountDeletionServer server)? onOpenServerSettings;

  final void Function(AccountDeletionServer server, String agentId)?
  onMoveElsewhere;

  final VoidCallback? onSignOut;

  @override
  State<AccountDeletionPage> createState() => _AccountDeletionPageState();
}

class _AccountDeletionPageState extends State<AccountDeletionPage>
    with WidgetsBindingObserver {
  RaftClient get client => widget.controller.client;

  int reads = 0;

  AccountDeletionChecklist? checklist;
  bool loaded = false;
  List<SoleOwnerServer> refusedSoleOwners = const [];

  List<AccountDeletionOthersAgent>? refusedOthersAgents;

  List<String>? forceAgentIds;
  bool forceConflict = false, busy = false, signInAgain = false;
  String? failureBanner;

  AccountDeletionReauth? redirect;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(read());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) reload();
  }

  void reload() {
    if (mounted) unawaited(read());
  }

  Future<void> read() async {
    final version = ++reads;
    AccountDeletionStatus? status;
    try {
      status = await client.accountDeletionStatus();
    } catch (_) {
      status = null;
    }
    if (!mounted || version != reads) return;
    setState(() {
      checklist = status?.checklist ?? checklist;
      loaded = true;
      if (status != null) refusedOthersAgents = null;
    });
  }

  void signOut() => (widget.onSignOut ?? () => unawaited(client.logout()))();

  Future<AccountDeletionOutcome> submit(AccountDeletionProof proof) async {
    String? scheduledFor;
    try {
      final status = await client.requestAccountDeletion(
        proof,
        forceAgentIds: forceAgentIds,
      );
      scheduledFor = status.scheduled ? status.scheduledFor : null;
    } catch (error) {
      final refusal = AccountDeletionRefusal.of(error);
      final forced = forceAgentIds != null;
      if (refusal is! AccountDeletionReauthRefused) forceAgentIds = null;
      if (refusal is AccountDeletionSoleOwner) {
        if (mounted) setState(() => refusedSoleOwners = refusal.servers);
        reload();
        return const AccountDeletionMoved();
      }
      if (refusal is AccountDeletionOthersAgentsRefused) {
        if (mounted) {
          setState(() {
            forceConflict = forced;
            refusedOthersAgents = refusal.agents;
          });
        }
        reload();
        return const AccountDeletionMoved();
      }
      if (refusal is AccountDeletionSignInAgain) {
        return const AccountDeletionNeedsSignIn();
      }
      if (refusal is AccountDeletionReauthRefused) {
        redirect = refusal.reauth;
        return const AccountDeletionMoved();
      }
      return AccountDeletionFailed(error);
    }
    client.accountDeletion.markRequested(scheduledFor);
    return const AccountDeletionMoved();
  }

  Future<void> prove(AccountDeletionReauth first) async {
    var next = first;
    while (mounted) {
      redirect = null;
      await showAccountDeletionProof(
        context,
        client,
        next,
        submit: submit,
        moveToReauth: (reauth) => redirect = reauth,
        onSignOut: signOut,
      );
      final again = redirect;
      if (again == null) break;
      next = again;
    }
    forceAgentIds = null;
  }

  Future<void> start(List<String>? force) async {
    forceAgentIds = force;
    setState(() {
      forceConflict = false;
      busy = true;
      failureBanner = null;
      signInAgain = false;
    });
    final outcome = await submit(AccountDeletionProof.none);
    if (!mounted) return;
    final shown = accountDeletionFailure(
      context,
      client,
      outcome,
      SecondFactorAnswerKind.password,
    );
    setState(() {
      busy = false;
      failureBanner = shown.banner;
      signInAgain = shown.signInAgain;
    });
    if (redirect case final reauth?) {
      redirect = null;
      await prove(reauth);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AccountDeletionChecklistView(
      controller: widget.controller,
      checklist: checklist,
      loaded: loaded,
      refusedSoleOwners: refusedSoleOwners,
      refusedOthersAgents: refusedOthersAgents,
      autoMoveAgentId: widget.moveAgentId,
      onAutoMoveHandled: widget.onMoveConsumed ?? () {},
      onReload: reload,
      onDelete: () => unawaited(start(null)),
      onForceUnbind: (ids) => unawaited(start(ids)),
      onOpenServerSettings: widget.onOpenServerSettings,
      onMoveElsewhere: widget.onMoveElsewhere,
      busy: busy,
      notice: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: RaftSpace.x2,
        children: [
          if (forceConflict)
            RaftBanner(
              key: const ValueKey('account-deletion-force-conflict'),
              status: RaftBannerRecipeStatus.warning,
              size: RaftBannerRecipeSize.sm,
              description: raftText(
                context,
                'More agents were added to your computers, so nothing was unbound. Check the list and confirm again.',
              ),
            ),
          if (failureBanner case final text?)
            RaftBanner(
              key: const ValueKey('account-deletion-failure'),
              status: RaftBannerRecipeStatus.warning,
              size: RaftBannerRecipeSize.sm,
              description: text,
            ),
          if (signInAgain) AccountDeletionSignInAgainBanner(onSignOut: signOut),
        ],
      ),
    );
  }
}
