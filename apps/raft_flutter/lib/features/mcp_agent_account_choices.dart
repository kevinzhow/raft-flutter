// Which account one Agent uses for an MCP App, as its Apps drawer offers it
// while the Server's MCP App accounts are on (Web 1.45 McpAgentAccountPanel's
// body): what it uses now, the accounts the viewer may give it, and why a
// choice can't be picked, as words on the row. The choices and what saving
// writes are [McpAgentAccountModel]; the drawer saves.
import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/managed_mcp_apps.dart';
import '../data/mcp_accounts.dart';

class McpAgentAccountChoices extends StatelessWidget {
  const McpAgentAccountChoices({
    super.key,
    required this.model,
    required this.appName,
    required this.agentName,
    required this.viewerUserId,
    required this.choice,
    required this.onChanged,
  });

  final McpAgentAccountModel model;
  final String appName, agentName;
  final String? viewerUserId;
  final String? choice;

  /// Null locks the choices (a save is under way).
  final ValueChanged<String?>? onChanged;

  McpJson? get _account =>
      model.view['account'] is Map ? mcpObject(model.view['account']) : null;

  String _status(Object? status) =>
      McpConnection({'id': '', 'status': status}).statusLabel;

  String _owner(BuildContext context, McpJson account) {
    final name = (account['ownerDisplayName'] as String?)?.trim();
    if (name != null && name.isNotEmpty) return name;
    // null is a deleted owner; absent (an older server) or blank is not.
    final left =
        account.containsKey('ownerDisplayName') &&
        account['ownerDisplayName'] == null;
    return raftText(context, left ? 'Former member' : 'A member');
  }

  /// "Team account", "Your account" or "Bob's account" (`mcpAgentAccountWho`).
  String _who(BuildContext context, McpJson account) {
    if (account['kind'] == 'shared') return raftText(context, 'Team account');
    if (viewerUserId != null && account['ownerUserId'] == viewerUserId) {
      return raftText(context, 'Your account');
    }
    return raftFormat(context, "{owner}'s account", {
      'owner': _owner(context, account),
    });
  }

  String? _label(McpJson row) => switch ((
    (row['label'] as String?)?.trim(),
    (row['name'] as String?)?.trim(),
  )) {
    (final String label, _) when label.isNotEmpty => label,
    (_, final String name) when name.isNotEmpty => name,
    _ => null,
  };

  ({String title, String detail}) _text(
    BuildContext context,
    McpAgentChoice choice,
  ) {
    String f(String text, [Map<String, Object?> values = const {}]) =>
        raftFormat(context, text, values);
    final unnamed = f('Unnamed connection');
    final account = _account;
    final usesIt = f('{agent} already uses it', {'agent': agentName});
    switch (choice) {
      case McpAgentChoiceShared(:final option, :final allAgents):
        final signedIn = option['signedInBy'] is Map
            ? mcpObject(option['signedInBy'])
            : null;
        final signer = (signedIn?['displayName'] as String?)?.trim();
        return (
          title: f('Team account'),
          detail: [
            _label(option) ?? unnamed,
            if (signedIn != null)
              f('Signed in by {name}', {
                'name': signer != null && signer.isNotEmpty
                    ? signer
                    : f(
                        signedIn['departed'] == true
                            ? 'Former member'
                            : 'A member',
                      ),
              }),
            if (allAgents) f('Default for all agents'),
            if (option['status'] != 'ready') f(_status(option['status'])),
            if (account?['kind'] == 'shared' &&
                account?['connectionId'] == option['connectionId'])
              usesIt,
          ].join(' · '),
        );
      case McpAgentChoiceTeam():
        final defaultCandidate = mcpRows(model.view['candidates'])
            .where((row) => row['isServerDefault'] == true)
            .firstOrNull;
        return (
          title: f('Team account'),
          detail: [
            if (mcpObject(model.view['binding'])['present'] == true)
              f('Chosen by an admin')
            else if (defaultCandidate != null) ...[
              switch ((defaultCandidate['name'] as String?)?.trim()) {
                final String name when name.isNotEmpty => name,
                _ => unnamed,
              },
              f('Default for all agents'),
              if (defaultCandidate['status'] != 'ready')
                f(_status(defaultCandidate['status'])),
            ],
            if (account?['kind'] == 'shared') usesIt,
          ].join(' · '),
        );
      case McpAgentChoiceCurrent():
        return (
          title: account == null ? '' : _who(context, account),
          detail: [
            ?(account == null ? null : _label(account)),
            if (account != null)
              f('{owner} gave it to {agent}', {
                'owner': _owner(context, account),
                'agent': agentName,
              }),
          ].join(' · '),
        );
      case McpAgentChoicePersonal(:final option):
        return (
          title: f('Your account'),
          detail: [
            _label(option) ?? unnamed,
            if (option['status'] != 'ready') f(_status(option['status'])),
            if (account?['kind'] == 'personal' &&
                account?['connectionId'] == option['connectionId'])
              usesIt,
          ].join(' · '),
        );
      case McpAgentChoiceNew(:final kind):
        final another = mcpRows(
          mcpObject(
            mcpObject(model.view['options'])['personal'],
          )['connections'],
        ).isNotEmpty;
        return (
          title: kind == McpAccountKind.personal
              ? f(
                  another
                      ? 'Sign in with another {app} account'
                      : 'Sign in with your {app} account',
                  {'app': appName},
                )
              : f('Connect a new team account'),
          detail: f("Opens {app}'s sign-in page", {'app': appName}),
        );
    }
  }

  String? _reason(BuildContext context, McpAgentBlock? block) {
    String f(String text) => raftFormat(context, text, {'agent': agentName});
    final account = _account;
    final owner = account == null
        ? ''
        : (account['ownerDisplayName'] as String?)?.trim() ?? '';
    return switch (block) {
      null || McpAgentBlock.notReady => null,
      McpAgentBlock.ownerFirst =>
        owner.isNotEmpty
            ? raftFormat(
                context,
                "{owner}'s account comes first. Only {owner} can take it back from {agent}.",
                {'owner': owner, 'agent': agentName},
              )
            : f(
                "Another member's account comes first. Only they can take it back from {agent}.",
              ),
      McpAgentBlock.noShared => f('No team account yet.'),
      McpAgentBlock.sharedBroken => f(
        "The team account an admin chose for {agent} can't be used now. Ask an admin.",
      ),
      McpAgentBlock.noChange => f(
        'Only an admin can choose which team account {agent} uses.',
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final account = _account;
    final label = account == null ? null : _label(account);
    final now = account == null
        ? raftText(context, 'No account it can use')
        : label == null
        ? _who(context, account)
        : raftFormat(context, '{who} · {account}', {
            'who': _who(context, account),
            'account': label,
          });
    final options = mcpObject(model.view['options']);
    final personal = mcpObject(options['personal']);
    // The panel's footnotes read the App's kind as sent (Web
    // McpAgentAccountPanel); only the choices assume OAuth when it's absent.
    final authKind = mcpObject(model.view['app'])['authKind'];
    final noPersonal =
        !model.otherPersonalCurrent &&
        model.ownCurrent == null &&
        mcpRows(personal['connections']).isEmpty &&
        personal['canConnectPersonal'] != true;
    final muted = t.scale(RaftTypeScale.caption, color: t.ui.foregroundMuted);
    return RaftAppEditorStack(
      children: [
        Text(
          raftFormat(context, 'Uses now: {account}', {'account': now}),
          key: const ValueKey('mcp-agent-account-current'),
          style: t.scale(RaftTypeScale.subhead),
        ),
        RaftRadioGroup<String>(
          value: choice,
          onChanged: onChanged,
          children: [
            for (final item in model.choices)
              () {
                final block = model.block(item);
                final (:title, :detail) = _text(context, item);
                final reason = _reason(context, block);
                return RaftRadioGroupItem<String>(
                  key: ValueKey('mcp-agent-account-${item.key}'),
                  value: item.key,
                  enabled: item is! McpAgentChoiceCurrent && block == null,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    spacing: RaftSpace.x1,
                    children: [
                      Text(
                        title,
                        style: t.scale(
                          RaftTypeScale.subhead,
                          weight: FontWeight.w700,
                        ),
                      ),
                      if (detail.isNotEmpty) Text(detail, style: muted),
                      if (reason != null) Text(reason, style: muted),
                    ],
                  ),
                );
              }(),
          ],
        ),
        if (model.otherPersonalCurrent)
          const RaftAppEditorFootnote(
            'A personal account can only be given by the person who signed in to it.',
          ),
        if (noPersonal)
          RaftAppEditorFootnote(
            raftFormat(
              context,
              authKind == 'oauth'
                  ? 'No one has given {agent} their own {app} account. A member can give theirs from App authorizations.'
                  : 'No one has given {agent} their own {app} account.',
              {'agent': agentName, 'app': appName},
            ),
          ),
        if (!model.canPin)
          RaftAppEditorFootnote(
            raftFormat(
              context,
              'Only an admin can choose which team account {agent} uses.',
              {'agent': agentName},
            ),
          )
        else if (authKind == 'headers')
          const RaftAppEditorFootnote(
            "API-key connections are added in the App's settings.",
          ),
      ],
    );
  }
}
