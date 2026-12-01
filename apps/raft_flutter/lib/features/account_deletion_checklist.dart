import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import 'account_deletion_agent_groups.dart';
import 'account_deletion_agent_row.dart';
import 'account_deletion_frame.dart';
import 'account_deletion_rows.dart';

class _AttentionDot extends StatelessWidget {
  const _AttentionDot();

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return ExcludeSemantics(
      child: Container(
        width: AccountDeletionMetrics.dot,
        height: AccountDeletionMetrics.dot,
        decoration: BoxDecoration(
          color: t.colors['attention-400'],
          borderRadius: BorderRadius.circular(RaftSpace.half),
          border: Border.all(
            color: t.colors['sticker-ink']!,
            width: AccountDeletionMetrics.edge,
          ),
        ),
      ),
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.text, {this.todo = false});
  final String text;
  final bool todo;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          RaftSpace.x4,
          RaftSpace.x3,
          RaftSpace.x4,
          RaftSpace.half,
        ),
        child: Row(
          spacing: RaftSpace.x2,
          children: [
            if (todo) const _AttentionDot(),
            Flexible(
              child: Text(
                text,
                style:
                    RaftTypography.heading(
                      t,
                      size: 13,
                      line: 18,
                      weight: FontWeight.w600,
                    ).copyWith(
                      color: todo
                          ? t.colors['attention-strong']
                          : t.colors['foreground-hint'],
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AccountDeletionChecklistView extends StatefulWidget {
  const AccountDeletionChecklistView({
    super.key,
    required this.controller,
    required this.checklist,
    required this.loaded,
    required this.refusedSoleOwners,
    required this.refusedOthersAgents,
    required this.autoMoveAgentId,
    required this.onAutoMoveHandled,
    required this.onReload,
    required this.onDelete,
    required this.onForceUnbind,
    required this.busy,
    required this.notice,
    this.onOpenServerSettings,
    this.onMoveElsewhere,
    this.now = DateTime.now,
  });
  final WorkspaceController controller;

  final AccountDeletionChecklist? checklist;

  final bool loaded;

  final List<SoleOwnerServer> refusedSoleOwners;

  final List<AccountDeletionOthersAgent>? refusedOthersAgents;
  final String? autoMoveAgentId;
  final VoidCallback onAutoMoveHandled, onReload, onDelete;

  final void Function(List<String> agentIds) onForceUnbind;
  final bool busy;

  final Widget notice;
  final void Function(AccountDeletionServer server)? onOpenServerSettings;
  final void Function(AccountDeletionServer server, String agentId)?
  onMoveElsewhere;
  final DateTime Function() now;

  @override
  State<AccountDeletionChecklistView> createState() =>
      _AccountDeletionChecklistState();
}

class _AccountDeletionChecklistState
    extends State<AccountDeletionChecklistView> {
  final transferred =
      <String, ({SoleOwnerServer server, String newOwnerName})>{};
  bool learnMoreOpen = false;

  RaftClient get client => widget.controller.client;

  List<SoleOwnerServer> get listed {
    final fromGet = widget.checklist?.soleOwnerServers ?? const [];
    final ids = {for (final server in fromGet) server.id};
    return [
      ...fromGet,
      for (final server in widget.refusedSoleOwners)
        if (!ids.contains(server.id)) server,
    ];
  }

  void handleTransferred(String serverId, String newOwnerName) {
    final server = listed.where((entry) => entry.id == serverId).firstOrNull;
    if (server == null) return;
    setState(
      () =>
          transferred[serverId] = (server: server, newOwnerName: newOwnerName),
    );
    widget.onReload();
  }

  Future<void> openForce(List<AccountDeletionOthersAgent> agents) async {
    String tr(String s) => raftText(context, s);
    await RaftConfirmDialog.show(
      context,
      RaftConfirmDialog(
        surfaceKey: const ValueKey('account-deletion-force-dialog'),
        confirmKey: const ValueKey('force-unbind-confirm'),
        title: raftFormat(
          context,
          agents.length == 1
              ? 'Force unbind {count} agent?'
              : 'Force unbind {count} agents?',
          {'count': agents.length},
        ),
        content: RaftForceUnbindAgentList(
          message: tr(
            'Their workspaces on your computers are lost. The agents themselves stay, with their messages and settings, and their owners can keep using them on another computer. Each owner gets a system notice.',
          ),
          listLabel: tr('Agents to unbind'),
          agents: [
            for (final agent in agents)
              (
                id: agent.id,
                name: agent.name,
                meta: agent.owner == null
                    ? raftFormat(context, 'No owner · {computerName}', {
                        'computerName': agent.computer.name,
                      })
                    : raftFormat(
                        context,
                        'Owner: {ownerName} · {computerName}',
                        {
                          'ownerName': agent.owner!.name,
                          'computerName': agent.computer.name,
                        },
                      ),
              ),
          ],
        ),
        confirmLabel: tr('Force unbind and request deletion'),
        loadingLabel: tr('Unbinding…'),
        confirmVariant: RaftButtonRecipeVariant.danger,
        onConfirm: () async =>
            widget.onForceUnbind([for (final agent in agents) agent.id]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String tr(String s) => raftText(context, s);
    final t = RaftTokens.of(context);
    final checklist = widget.checklist;
    final mustResolve =
        [
          ...listed,
          for (final entry in transferred.values)
            if (!listed.any((server) => server.id == entry.server.id))
              entry.server,
        ]..sort((a, b) {
          final byName = a.name.compareTo(b.name);
          return byName != 0 ? byName : a.id.compareTo(b.id);
        });
    final blocking = [
      for (final server in listed)
        if (!transferred.containsKey(server.id)) server,
    ];
    final othersAgents = widget.refusedOthersAgents != null
        ? ([...widget.refusedOthersAgents!]
            ..sort(accountDeletionOthersAgentOrder))
        : accountDeletionOthersAgents(checklist);
    final needsAction = blocking.length + othersAgents.length;

    final graceDays = checklist?.graceDays;
    final effectiveDate = graceDays == null
        ? ''
        : accountDeletionDate(
            context,
            widget.now().add(Duration(days: graceDays)).toIso8601String(),
          );
    final newOwners = {
      for (final entry in transferred.entries)
        entry.key: entry.value.newOwnerName,
    };
    final agentGroups = accountDeletionAgentGroups(checklist, newOwners);
    final soleMemberServers = checklist?.soleMemberServers ?? const [];
    final paidServers = checklist?.paidServersEndingAtPeriodEnd ?? const [];
    final automatic =
        soleMemberServers.length +
        (agentGroups == null ? 1 : agentGroups.length) +
        paidServers.length;
    var effectRows = 0;
    bool firstEffect() => effectRows++ == 0;

    final body = Text(
      graceDays == null
          ? tr(
              "Here's what happens to your servers and agents when the deletion takes effect.",
            )
          : accountDeletionCountText(
              context,
              graceDays,
              "It takes effect {count} day after you confirm. Here's what happens to your servers and agents then.",
              "It takes effect {count} days after you confirm. Here's what happens to your servers and agents then.",
            ),
      key: const ValueKey('account-deletion-lead'),
      style: RaftTypography.heading(
        t,
        size: 15,
        line: 22,
        weight: FontWeight.w400,
      ).copyWith(color: t.muted),
    );
    final rowsStyleHint = RaftTypography.heading(
      t,
      size: 14,
      line: 20,
      weight: FontWeight.w400,
    ).copyWith(color: t.muted);

    return Column(
      key: const ValueKey('account-deletion-page'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RaftSpace.x5,
      children: [
        body,
        RaftCard(
          clip: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (needsAction > 0)
                _GroupLabel(
                  raftFormat(context, 'Needs action ({count})', {
                    'count': needsAction,
                  }),
                  todo: true,
                ),
              if (mustResolve.isNotEmpty)
                Column(
                  key: const ValueKey('account-deletion-must-resolve'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (index, server) in mustResolve.indexed)
                      SoleOwnerTransferRow(
                        key: ValueKey(
                          'account-deletion-transfer-row-${server.id}',
                        ),
                        client: client,
                        server: server,
                        first: index == 0,
                        newOwnerName: transferred[server.id]?.newOwnerName,
                        onTransferred: handleTransferred,
                        onOpenServerSettings: widget.onOpenServerSettings,
                      ),
                  ],
                ),
              if (othersAgents.isNotEmpty)
                OthersAgentsOnComputers(
                  client: client,
                  agents: othersAgents,
                  onChanged: widget.onReload,
                ),
              if (needsAction > 0 && automatic > 0) ...[
                const SizedBox(height: RaftSpace.x3),
                const RaftSeparator(
                  key: ValueKey('account-deletion-groups-separator'),
                ),
                _GroupLabel(
                  raftFormat(
                    context,
                    'The rest happens automatically ({count})',
                    {'count': automatic},
                  ),
                ),
              ],
              DecoratedBox(
                key: const ValueKey('account-deletion-effects'),
                decoration: BoxDecoration(
                  border: mustResolve.isNotEmpty && needsAction == 0
                      ? Border(
                          top: BorderSide(color: t.colors['line-hairline']!),
                        )
                      : null,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final server in soleMemberServers)
                      AccountDeletionChecklistRow(
                        key: ValueKey(
                          'account-deletion-sole-member-${server.id}',
                        ),
                        first: firstEffect(),
                        glyph: RaftGlyph.building2,
                        name: server.name,
                        detail: tr('Only you'),
                        outcome: Text(
                          tr(
                            'Closes, and its channels and files can no longer be opened',
                          ),
                        ),
                      ),
                    if (agentGroups == null)
                      AccountDeletionChecklistRow(
                        key: const ValueKey('account-deletion-agents-general'),
                        first: firstEffect(),
                        glyph: RaftGlyph.bot,
                        name: tr('Your agents'),
                        outcome: Text(
                          tr(
                            "Go to their server's Owner; your personal assistant is archived",
                          ),
                        ),
                        children: [
                          AccountDeletionRowNote(tr('They stop now.')),
                        ],
                      )
                    else
                      for (final group in agentGroups)
                        AccountDeletionAgentRow(
                          key: ValueKey(
                            'account-deletion-agent-row-${group.key}',
                          ),
                          controller: widget.controller,
                          group: group,
                          first: firstEffect(),
                          autoMoveAgentId: widget.autoMoveAgentId,
                          onAutoMoveHandled: widget.onAutoMoveHandled,
                          onChanged: widget.onReload,
                          onMoveElsewhere: widget.onMoveElsewhere,
                        ),
                    for (final server in paidServers)
                      AccountDeletionChecklistRow(
                        key: ValueKey('account-deletion-paid-${server.id}'),
                        first: firstEffect(),
                        glyph: RaftGlyph.creditCard,
                        name: raftFormat(context, 'Billing for {serverName}', {
                          'serverName': server.name,
                        }),
                        detail: tr('Paid by you'),
                        outcome: Text(
                          server.periodEnd == null
                              ? tr(
                                  'Billing stops at the end of the current period',
                                )
                              : raftFormat(context, 'Billing stops on {date}', {
                                  'date': accountDeletionDate(
                                    context,
                                    server.periodEnd,
                                  ),
                                }),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RaftButton(
              key: const ValueKey('account-deletion-more-toggle'),
              label: tr('Learn more: messages, sign-in and keys'),
              glyph: learnMoreOpen
                  ? RaftGlyph.chevronDown
                  : RaftGlyph.chevronRight,
              variant: RaftControlVariant.ghost,
              onPressed: () => setState(() => learnMoreOpen = !learnMoreOpen),
            ),
            if (learnMoreOpen)
              Padding(
                key: const ValueKey('account-deletion-more'),
                padding: const EdgeInsets.only(
                  left: RaftSpace.x5,
                  top: AccountDeletionMetrics.gap10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: RaftSpace.x1_5,
                  children: [
                    for (final line in const [
                      'Messages you sent stay, shown as “Deleted user”.',
                      "Once you confirm, you're signed out on every device.",
                      "Your computers' and agents' keys stop working right away; on the deletion date your computers are deleted.",
                      'On the deletion date your profile and avatar are deleted.',
                    ])
                      Text('•  ${tr(line)}', style: rowsStyleHint),
                  ],
                ),
              ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: RaftSpace.x2,
          children: [
            RaftButton(
              key: const ValueKey('account-deletion-confirm'),
              label: effectiveDate.isEmpty
                  ? tr('Delete account')
                  : raftFormat(context, 'Delete account · Effective {date}', {
                      'date': effectiveDate,
                    }),
              glyph: RaftGlyph.trash2,
              variant: RaftControlVariant.danger,
              size: RaftButtonRecipeSize.lg,
              expand: true,
              busy: widget.busy,
              onPressed: !widget.loaded || needsAction > 0 || widget.busy
                  ? null
                  : widget.onDelete,
            ),
            if (needsAction > 0)
              Column(
                key: const ValueKey('account-deletion-why'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: RaftSpace.x1,
                children: [
                  if (blocking.isNotEmpty)
                    _Why(
                      raftFormat(
                        context,
                        'First choose a new Owner for {servers}',
                        {
                          'servers': accountDeletionList(context, [
                            for (final server in blocking) server.name,
                          ]),
                        },
                      ),
                    ),
                  if (othersAgents.isNotEmpty)
                    _Why(
                      key: const ValueKey('account-deletion-why-others-agents'),
                      accountDeletionCountText(
                        context,
                        othersAgents.length,
                        "First wait for {count} other person's agent to leave your computers",
                        "First wait for {count} other people's agents to leave your computers",
                      ),
                    ),
                ],
              ),
            if (othersAgents.isNotEmpty)
              RaftButton(
                key: const ValueKey('account-deletion-force-unbind'),
                label: tr('Force unbind and request deletion'),
                glyph: RaftGlyph.unlink,
                variant: RaftControlVariant.outline,
                size: RaftButtonRecipeSize.lg,
                expand: true,
                onPressed: !widget.loaded || blocking.isNotEmpty || widget.busy
                    ? null
                    : () => openForce(othersAgents),
              ),
            Row(
              spacing: RaftSpace.x1_5,
              children: [
                ExcludeSemantics(
                  child: RaftIcon(
                    RaftGlyph.undo2,
                    size: 16,
                    color: t.colors['foreground-hint'],
                  ),
                ),
                Expanded(
                  child: Text(
                    graceDays == null
                        ? tr('Sign in before the deletion date to cancel')
                        : accountDeletionCountText(
                            context,
                            graceDays,
                            'Sign in within {count} day to cancel',
                            'Sign in within {count} days to cancel',
                          ),
                    style: rowsStyleHint,
                  ),
                ),
              ],
            ),
            widget.notice,
          ],
        ),
      ],
    );
  }
}

class _Why extends StatelessWidget {
  const _Why(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Row(
      spacing: RaftSpace.x2,
      children: [
        const _AttentionDot(),
        Expanded(
          child: Text(
            text,
            style: RaftTypography.heading(
              t,
              size: 14,
              line: 20,
              weight: FontWeight.w400,
            ).copyWith(color: t.semantic.foreground),
          ),
        ),
      ],
    );
  }
}
