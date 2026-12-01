import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import 'account_deletion_frame.dart' show AccountDeletionMetrics;
import 'agent_owner_notify.dart';

enum AccountDeletionRowTone { normal, todo, done }

class AccountDeletionChecklistRow extends StatelessWidget {
  const AccountDeletionChecklistRow({
    super.key,
    required this.glyph,
    required this.name,
    required this.outcome,
    this.tone = AccountDeletionRowTone.normal,
    this.detail,
    this.children = const [],
    this.first = false,
  });
  final RaftGlyph glyph;

  final AccountDeletionRowTone tone;

  final String name;
  final String? detail;

  final Widget outcome;

  final List<Widget> children;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 640;
    final iconColor = switch (tone) {
      AccountDeletionRowTone.todo => t.colors['attention-strong']!,
      AccountDeletionRowTone.done => t.colors['success-strong']!,
      AccountDeletionRowTone.normal => t.muted,
    };
    final nameText = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          style: t.scale(
            RaftTypeScale.body,
            weight: FontWeight.w600,
            color: t.semantic.foreground,
          ),
        ),
        if (detail != null)
          Text(detail!, style: t.scale(RaftTypeScale.callout, color: t.muted)),
      ],
    );
    final arrow = ExcludeSemantics(
      child: RaftIcon(
        RaftGlyph.arrowRight,
        size: 16,
        color: t.colors['foreground-hint'] ?? t.muted,
      ),
    );
    final outcomeColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: RaftSpace.half,
      children: [
        DefaultTextStyle.merge(
          style: t.scale(RaftTypeScale.body, color: t.semantic.foreground),
          child: outcome,
        ),
        ...children,
      ],
    );
    final icon = Padding(
      padding: const EdgeInsets.only(top: RaftSpace.half),
      child: ExcludeSemantics(
        child: RaftIcon(glyph, size: 16, color: iconColor),
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: first
            ? null
            : Border(top: BorderSide(color: t.colors['line-hairline']!)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: RaftSpace.x4,
          vertical: AccountDeletionMetrics.rowPadding,
        ),
        child: wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: RaftSpace.x5, child: icon),
                  const SizedBox(width: RaftSpace.x3),
                  Expanded(flex: 5, child: nameText),
                  const SizedBox(width: RaftSpace.x3),
                  Padding(
                    padding: const EdgeInsets.only(top: RaftSpace.x1),
                    child: arrow,
                  ),
                  const SizedBox(width: RaftSpace.x3),
                  Expanded(flex: 7, child: outcomeColumn),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: RaftSpace.x1_5,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: RaftSpace.x5, child: icon),
                      const SizedBox(width: RaftSpace.x3),
                      Expanded(child: nameText),
                    ],
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: RaftSpace.x5,
                        child: Padding(
                          padding: const EdgeInsets.only(top: RaftSpace.x1),
                          child: Center(child: arrow),
                        ),
                      ),
                      const SizedBox(width: RaftSpace.x3),
                      Expanded(child: outcomeColumn),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}

class AccountDeletionRowNote extends StatelessWidget {
  const AccountDeletionRowNote(this.text, {super.key, this.danger = false});
  final String text;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Text(
      text,
      style: t.scale(
        RaftTypeScale.callout,
        color: danger ? t.colors['danger-strong']! : t.muted,
      ),
    );
  }
}

class SoleOwnerTransferRow extends StatefulWidget {
  const SoleOwnerTransferRow({
    super.key,
    required this.client,
    required this.server,
    required this.newOwnerName,
    required this.onTransferred,
    this.onOpenServerSettings,
    this.first = false,
  });
  final RaftClient client;
  final SoleOwnerServer server;

  final String? newOwnerName;
  final void Function(String serverId, String newOwnerName) onTransferred;

  final void Function(AccountDeletionServer server)? onOpenServerSettings;
  final bool first;

  @override
  State<SoleOwnerTransferRow> createState() => _SoleOwnerTransferRowState();
}

class _SoleOwnerTransferRowState extends State<SoleOwnerTransferRow> {
  List<TransferCandidate>? candidates;
  bool loadFailed = false, busy = false, failed = false;
  String? chosen;
  bool live = true;

  bool get done => widget.newOwnerName != null;

  @override
  void initState() {
    super.initState();
    if (!done) unawaited(load());
  }

  @override
  void dispose() {
    live = false;
    super.dispose();
  }

  Future<void> load() async {
    try {
      final list = await widget.client.accountDeletionTransferCandidates(
        widget.server.id,
        widget.client.user?.id,
      );
      if (live) setState(() => candidates = list);
    } catch (_) {
      if (live) setState(() => loadFailed = true);
    }
  }

  Future<void> transfer() async {
    final candidate = candidates
        ?.where((entry) => entry.userId == chosen)
        .firstOrNull;
    if (candidate == null || busy) return;
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      await widget.client.makeServerOwner(widget.server.id, candidate.userId);
      widget.onTransferred(widget.server.id, candidate.name);
    } catch (_) {
      if (live) {
        setState(() {
          busy = false;
          failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    String tr(String s) => raftText(context, s);
    final server = widget.server;
    final others = server.memberCount - 1 < 1 ? 1 : server.memberCount - 1;
    final noCandidates = candidates != null && candidates!.isEmpty;
    return AccountDeletionChecklistRow(
      key: ValueKey('account-deletion-transfer-${server.id}'),
      first: widget.first,
      glyph: done ? RaftGlyph.circleCheck : RaftGlyph.crown,
      tone: done ? AccountDeletionRowTone.done : AccountDeletionRowTone.todo,
      name: server.name,
      detail: accountDeletionCountText(
        context,
        others,
        done
            ? '{count} other member'
            : "{count} other member, and you're the only Owner",
        done
            ? '{count} other members'
            : "{count} other members, and you're the only Owner",
      ),
      outcome: done
          ? Wrap(
              spacing: RaftSpace.x1_5,
              runSpacing: RaftSpace.x1,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  raftFormat(
                    context,
                    'Goes to {memberName}, who manages it from now on',
                    {'memberName': widget.newOwnerName},
                  ),
                ),
                RaftBadge(
                  label: tr('Handled'),
                  appearance: RaftBadgeRecipeAppearance.soft,
                  variant: RaftBadgeRecipeVariant.success,
                  glyph: RaftGlyph.check,
                ),
              ],
            )
          : Text(tr('Choose a new Owner to take it over first')),
      children: [
        if (!done && noCandidates)
          Wrap(
            spacing: RaftSpace.x1,
            children: [
              AccountDeletionRowNote(
                tr(
                  'No one here can become an Owner. Delete the server instead.',
                ),
              ),
              if (widget.onOpenServerSettings != null)
                RaftTextLink(
                  key: ValueKey('account-deletion-open-settings-${server.id}'),
                  label: tr('Open server settings'),
                  onPressed: () => widget.onOpenServerSettings!(server),
                ),
            ],
          )
        else if (!done)
          Padding(
            padding: const EdgeInsets.only(top: RaftSpace.x2),
            child: Wrap(
              spacing: RaftSpace.x2,
              runSpacing: RaftSpace.x2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: AccountDeletionMetrics.selectMin,
                    maxWidth: AccountDeletionMetrics.selectMax,
                  ),
                  child: RaftSelectField<String>(
                    key: ValueKey(
                      'account-deletion-transfer-select-${server.id}',
                    ),
                    label: raftFormat(context, 'New owner of {serverName}', {
                      'serverName': server.name,
                    }),
                    placeholder: tr('Transfer to…'),
                    value: chosen,
                    items: [
                      for (final candidate
                          in candidates ?? const <TransferCandidate>[])
                        RaftSelectItem(
                          value: candidate.userId,
                          label: candidate.name,
                        ),
                    ],
                    onChanged: busy || candidates == null
                        ? null
                        : (value) => setState(() {
                            chosen = value;
                            failed = false;
                          }),
                  ),
                ),
                RaftButton(
                  key: ValueKey(
                    'account-deletion-transfer-confirm-${server.id}',
                  ),
                  label: tr('Make owner'),
                  variant: RaftControlVariant.outline,
                  size: RaftButtonRecipeSize.lg,
                  busy: busy,
                  loadingLabel: tr('Making owner…'),
                  onPressed: chosen == null || busy ? null : transfer,
                ),
              ],
            ),
          ),
        if (loadFailed)
          AccountDeletionRowNote(
            tr("Couldn't load this server's members."),
            danger: true,
          ),
        if (failed)
          AccountDeletionRowNote(
            tr("Couldn't make them an Owner. Try again."),
            danger: true,
          ),
      ],
    );
  }
}

String accountDeletionCountText(
  BuildContext context,
  int count,
  String one,
  String other,
) => raftFormat(context, count == 1 ? one : other, {'count': count});

class OthersAgentsOnComputers extends StatefulWidget {
  const OthersAgentsOnComputers({
    super.key,
    required this.client,
    required this.agents,
    required this.onChanged,
  });
  final RaftClient client;

  final List<AccountDeletionOthersAgent> agents;

  final VoidCallback onChanged;

  @override
  State<OthersAgentsOnComputers> createState() =>
      _OthersAgentsOnComputersState();
}

class _OthersAgentsOnComputersState extends State<OthersAgentsOnComputers> {
  late final AgentOwnerNotifier notifier = AgentOwnerNotifier(
    send: (ids) async {
      try {
        return await postNotifyAgentOwners(
          (method, path, {data}) =>
              widget.client.request(method, path, data: data),
          accountDeletionNotifyPath,
          ids,
        );
      } finally {
        if (mounted) widget.onChanged();
      }
    },
  );

  @override
  void dispose() {
    notifier.dispose();
    super.dispose();
  }

  OthersAgent othersAgent(AccountDeletionOthersAgent agent) => OthersAgent(
    id: agent.id,
    name: agent.name,
    owner: agent.owner,
    ownerNotifiedAt: agent.ownerNotifiedAt,
    ownerNextNotifyAt: agent.ownerNextNotifyAt,
    personalAssistant: agent.personalAssistant,
  );

  bool canNotifyNow(OthersAgent agent) =>
      notifier.ownerNow(agent) != null &&
      !notifier.nextReminder(agent).limited &&
      !notifier.busy.contains(agent.id);

  @override
  Widget build(BuildContext context) {
    String tr(String s) => raftText(context, s);
    final t = RaftTokens.of(context);
    return ListenableBuilder(
      listenable: notifier,
      builder: (context, _) {
        final agents = [for (final a in widget.agents) othersAgent(a)];
        final notifiable = [
          for (final agent in agents)
            if (canNotifyNow(agent)) agent.id,
        ];
        final withOwner = agents
            .where((agent) => notifier.ownerNow(agent) != null)
            .length;
        return Column(
          key: const ValueKey('account-deletion-others-agents'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(
                left: RaftSpace.x4,
                top: RaftSpace.x3,
                right: RaftSpace.x4,
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: RaftSpace.x3,
                children: [
                  Text(
                    tr("Other people's agents on your computers"),
                    style: RaftTypography.heading(
                      t,
                      size: 13,
                      line: 18,
                      weight: FontWeight.w600,
                    ).copyWith(color: t.muted),
                  ),
                  if (withOwner > 1)
                    RaftButton(
                      key: const ValueKey('account-deletion-notify-all'),
                      label: tr('Notify all owners'),
                      glyph: RaftGlyph.send,
                      variant: RaftControlVariant.ghost,
                      onPressed: notifiable.isEmpty
                          ? null
                          : () => notifier.notify(notifiable),
                    ),
                ],
              ),
            ),
            for (final (index, agent) in widget.agents.indexed)
              AccountDeletionChecklistRow(
                key: ValueKey('account-deletion-others-agent-${agent.id}'),
                first: index == 0,
                glyph: RaftGlyph.bot,
                tone: AccountDeletionRowTone.todo,
                name: agent.name,
                detail: _otherAgentDetail(
                  context,
                  agent,
                  notifier.ownerNow(othersAgent(agent)),
                ),
                outcome: Text(tr('Has to move to another computer first')),
                children: [
                  AgentOwnerNotifyActions(
                    agent: othersAgent(agent),
                    notifier: notifier,
                    testIdPrefix: 'account-deletion',
                  ),
                ],
              ),
          ],
        );
      },
    );
  }
}

String _otherAgentDetail(
  BuildContext context,
  AccountDeletionOthersAgent agent,
  AgentOwner owner,
) {
  final values = {
    'ownerName': owner?.name,
    'serverName': agent.server.name,
    'computerName': agent.computer.name,
  };
  return raftFormat(
    context,
    owner == null
        ? 'No owner · {serverName} · {computerName}'
        : 'Owner: {ownerName} · {serverName} · {computerName}',
    values,
  );
}
