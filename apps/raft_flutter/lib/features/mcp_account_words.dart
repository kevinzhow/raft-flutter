// The words an MCP App account's parts become (Web 1.45 mcpAccountView.ts and
// McpAccountRow): whose account it is, the account an Agent uses now as one
// line, and who uses an account. The parts themselves are
// data/mcp_agent_accounts.dart, which stays pure; only this file needs a
// BuildContext, and every surface that says these things reads it from here.
import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart' show raftFormat, raftText;

import '../data/mcp_agent_accounts.dart';
import '../data/workspace_controller.dart';

/// Names at most this many Agents, then "and N more" (`MAX_NAMES`).
const _maxNames = 3;

/// A personal account's owner: their name, "Former member" once they left the
/// server, else "A member" (`mcpAgentAccountOwnerName`, `mcpAccountOwnerName`).
String mcpAccountOwnerText(BuildContext context, McpAccountOwner owner) =>
    switch (owner) {
      McpAccountOwnerNamed(:final name) => name,
      McpAccountOwnerDeparted() => raftText(context, 'Former member'),
      McpAccountOwnerUnnamed() => raftText(context, 'A member'),
    };

/// "Team account", "Your account" or "Bob's account" (`mcpAgentAccountWho`).
String mcpAccountWhoText(
  BuildContext context,
  McpAccountWho who,
  McpAccountOwner owner,
) => switch (who) {
  McpAccountWho.team => raftText(context, 'Team account'),
  McpAccountWho.mine => raftText(context, 'Your account'),
  McpAccountWho.otherPerson => raftFormat(context, "{owner}'s account", {
    'owner': mcpAccountOwnerText(context, owner),
  }),
};

/// Who may sign an account in again: any admin for a team one, its owner for
/// a personal one (`McpAccountRow`'s `whoCanSignIn`).
String mcpAccountSignInText(
  BuildContext context,
  McpAccountWho who,
  McpAccountOwner owner,
) => switch (who) {
  McpAccountWho.team => raftText(context, 'Any admin can sign in again'),
  McpAccountWho.mine => raftText(context, 'You can sign in again'),
  McpAccountWho.otherPerson => raftFormat(
    context,
    '{owner} can sign in again',
    {'owner': mcpAccountOwnerText(context, owner)},
  ),
};

/// The account an Agent uses now, as one line (`mcpAgentAccountLine`).
String mcpAccountLineText(BuildContext context, McpAccountLine line) =>
    switch (line) {
      McpNoAccountLine() => raftText(context, 'No account it can use'),
      McpAccountWhoLine(:final who, :final owner, :final label) =>
        label == null
            ? mcpAccountWhoText(context, who, owner)
            : raftFormat(context, '{who} · {account}', {
                'who': mcpAccountWhoText(context, who, owner),
                'account': label,
              }),
    };

/// Who uses an account: up to three names and "and N more", else "No agents"
/// (`McpAccountRow`'s `namesLine`; its faces are not ported).
String mcpAccountAgentsText(BuildContext context, List<String> names) {
  if (names.isEmpty) return raftText(context, 'No agents');
  if (names.length > _maxNames) {
    return raftFormat(context, '{names} and {count} more', {
      'names': names.take(_maxNames).join(', '),
      'count': names.length - _maxNames,
    });
  }
  return names.join(', ');
}

/// An Agent's display name from the entity directory, else its name, else the
/// head of its id (Web reads the agent store the same way).
String mcpAgentName(WorkspaceController w, String id) {
  final agent = w.services.entityDirectory.agent(id);
  final name = agent?['displayName'] ?? agent?['name'];
  return name is String && name.isNotEmpty
      ? name
      : id.substring(0, id.length < 8 ? id.length : 8);
}
