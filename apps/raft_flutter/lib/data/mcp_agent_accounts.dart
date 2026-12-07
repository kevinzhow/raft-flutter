// One MCP App account as the Accounts section reads it: whose it is, what it
// is called, and the account each of the viewer's own Agents uses for the App
// now (the App view's `myAgents`, R15). Web 1.45 mcpAccountView.ts
// (`mcpAgentAccountLine`, `mcpAgentAccountWho`, `mcpAgentAccountOwnerName`
// and `mcpAccountOwnerName`). Pure: no Flutter, no BuildContext, no HTTP; the
// words these parts become are features/mcp_account_words.dart.

/// `shared` (the admins') or `personal` (a member's own). An older server
/// sends no kind: shared.
enum McpAccountKind {
  shared,
  personal;

  static McpAccountKind parse(Object? value) =>
      value == 'personal' ? personal : shared;
}

/// A person on an account (`McpUserRef`): who signed it in, whose own it is.
class McpPerson {
  const McpPerson({
    required this.userId,
    required this.departed,
    this.displayName,
  });

  static McpPerson? parse(Object? value) => switch (value) {
    {'userId': final String userId} => McpPerson(
      userId: userId,
      departed: value['departed'] == true,
      displayName: value['displayName'] as String?,
    ),
    _ => null,
  };

  final String userId;
  final bool departed;
  final String? displayName;
}

/// One Agent on an account row (`McpAccountAgent`).
typedef McpAccountRowAgent = ({String agentId, bool inExternalChannels});

/// Whose account it is (`mcpAgentAccountWho`): the admins' team account, the
/// viewer's own, or another person's.
enum McpAccountWho { team, mine, otherPerson }

/// How a line names a personal account's owner when it is not the viewer's
/// (`mcpAgentAccountOwnerName`, `mcpAccountOwnerName`).
sealed class McpAccountOwner {
  const McpAccountOwner();
}

/// The server sent their display name.
final class McpAccountOwnerNamed extends McpAccountOwner {
  const McpAccountOwnerNamed(this.name);
  final String name;
}

/// They left the server, or the account's owner was deleted: "Former member".
final class McpAccountOwnerDeparted extends McpAccountOwner {
  const McpAccountOwnerDeparted();
}

/// The server sent no name at all (an older one): "A member", never guessed.
final class McpAccountOwnerUnnamed extends McpAccountOwner {
  const McpAccountOwnerUnnamed();
}

/// The provider's label (an email, a workspace), else the account's name;
/// null when the server sent neither (the caller says "Unnamed connection").
String? mcpAccountLabel(Object? label, Object? name) {
  for (final value in [label, name]) {
    if (value is String && value.trim().isNotEmpty) return value.trim();
  }
  return null;
}

/// Whose the [kind] account owned by [ownerUserId] is, to [viewerUserId].
McpAccountWho mcpAccountWho({
  required McpAccountKind kind,
  required String? ownerUserId,
  required String? viewerUserId,
}) => switch (kind) {
  McpAccountKind.shared => McpAccountWho.team,
  McpAccountKind.personal =>
    viewerUserId != null && ownerUserId == viewerUserId
        ? McpAccountWho.mine
        : McpAccountWho.otherPerson,
};

/// A Connection's owner (`McpConnectionView.owner`) as its line names them:
/// their name, else "Former member" once they left the server (or the server
/// sent no owner), else "A member" (`mcpAccountOwnerName`).
McpAccountOwner mcpConnectionOwner(McpPerson? owner) {
  final name = owner?.displayName?.trim();
  if (name != null && name.isNotEmpty) return McpAccountOwnerNamed(name);
  return owner == null || owner.departed
      ? const McpAccountOwnerDeparted()
      : const McpAccountOwnerUnnamed();
}

/// The account one Agent uses for an App now (`McpAgentAccountView`).
class McpAgentAccount {
  const McpAgentAccount({
    required this.kind,
    required this.ownerUserId,
    required this.owner,
    required this.label,
    required this.connectionId,
  });

  /// One `myAgents[].account`; null when the server admits the Agent none.
  static McpAgentAccount? parse(Object? value) {
    if (value is! Map) return null;
    final name = (value['ownerDisplayName'] as String?)?.trim();
    return McpAgentAccount(
      kind: McpAccountKind.parse(value['kind']),
      ownerUserId: value['ownerUserId'] as String?,
      owner: name != null && name.isNotEmpty
          ? McpAccountOwnerNamed(name)
          // null is a deleted owner; absent (an older server) or blank is not.
          : value.containsKey('ownerDisplayName') &&
                value['ownerDisplayName'] == null
          ? const McpAccountOwnerDeparted()
          : const McpAccountOwnerUnnamed(),
      label: mcpAccountLabel(value['label'], value['name']),
      connectionId: value['connectionId'] as String?,
    );
  }

  final McpAccountKind kind;

  /// A personal account's owner; absent on a team one and on older servers.
  final String? ownerUserId;
  final McpAccountOwner owner;

  /// The provider's label, else the account's name; null when it has neither.
  final String? label;

  /// Only while the viewer may see it: their own account, or an App they
  /// manage.
  final String? connectionId;

  McpAccountWho who(String? viewerUserId) => mcpAccountWho(
    kind: kind,
    ownerUserId: ownerUserId,
    viewerUserId: viewerUserId,
  );
}

/// One of the viewer's own Agents and the account it uses for the App now
/// (one entry of the App view's `myAgents`).
class McpMyAgent {
  const McpMyAgent({required this.agentId, required this.account});

  /// `myAgents` as the App view sends it; an entry without an id is dropped.
  static List<McpMyAgent> parse(Object? value) => [
    if (value is List)
      for (final row in value.whereType<Map>())
        if (row['agentId'] case final String agentId)
          McpMyAgent(
            agentId: agentId,
            account: McpAgentAccount.parse(row['account']),
          ),
  ];

  final String agentId;

  /// Null: the server admits this Agent no account for the App.
  final McpAgentAccount? account;
}

/// What an Agent's account line says (`mcpAgentAccountLine`).
sealed class McpAccountLine {
  const McpAccountLine();
}

/// The server admits the Agent no account: "No account it can use".
final class McpNoAccountLine extends McpAccountLine {
  const McpNoAccountLine();
}

/// "{who} · {account}", or the who alone when the account has no label.
final class McpAccountWhoLine extends McpAccountLine {
  const McpAccountWhoLine({
    required this.who,
    required this.owner,
    required this.label,
  });

  final McpAccountWho who;

  /// Names the owner only while [who] is [McpAccountWho.otherPerson].
  final McpAccountOwner owner;
  final String? label;
}

/// The [account] an Agent uses now, as one line's parts; null is the Agent
/// the server admits none.
McpAccountLine mcpAgentAccountLine(
  McpAgentAccount? account, {
  required String? viewerUserId,
}) => account == null
    ? const McpNoAccountLine()
    : McpAccountWhoLine(
        who: account.who(viewerUserId),
        owner: account.owner,
        label: account.label,
      );
