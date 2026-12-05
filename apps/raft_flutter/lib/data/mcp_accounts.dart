// MCP App accounts (RFC 087), as Web 1.45 reads and writes them:
// mcpAccountsApi.ts (the `/api/mcp` account calls), mcpAppApi.ts (their
// views), authorizedAccountsView.ts and mcpAccountAgentRows.ts (how a row and
// an account's agent picker read them). Pure apart from [McpAccountsApi].
import 'managed_mcp_apps.dart';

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

/// One account of `GET /mcp/accounts` (`McpAccountRow`).
class McpAccount {
  McpAccount(McpJson json)
    : connectionId = json['connectionId'] as String,
      appId = mcpObject(json['app'])['id'] as String? ?? '',
      appName = mcpObject(json['app'])['name'] as String? ?? '',
      appLogo = mcpObject(json['app'])['logoUrl'] as String?,
      name = json['name'] as String?,
      label = json['label'] as String?,
      kind = McpAccountKind.parse(json['kind']),
      authKind = switch (json['authKind']) {
        'oauth' => McpAuthKind.oauth,
        'headers' => McpAuthKind.headers,
        _ => null,
      },
      owner = McpPerson.parse(json['owner']),
      status = json['status'] as String? ?? '',
      allAgents = json['allAgents'] == true,
      agents = [
        for (final agent in mcpRows(json['agents']))
          if (agent['agentId'] case final String id)
            (
              agentId: id,
              inExternalChannels: agent['inExternalChannels'] == true,
            ),
      ];

  final String connectionId, appId, appName, status;
  final String? appLogo, name, label;
  final McpAccountKind kind;

  /// Absent from a server older than the field: unknown, never guessed.
  final McpAuthKind? authKind;
  final McpPerson? owner;

  /// A shared account that is the App's default ("All agents").
  final bool allAgents;
  final List<McpAccountRowAgent> agents;

  /// Sign in again and Sign out apply: a personal account always signs in
  /// with OAuth (the server refuses personal API keys); a shared one only
  /// when the server says so (`accountRowSignsIn`).
  bool get signsIn =>
      kind == McpAccountKind.personal || authKind == McpAuthKind.oauth;

  /// The sign-in ran out or was never finished (`accountRowExpired`).
  bool get expired => status == 'needs_auth' || status == 'expired';

  /// The provider's label (an email, a workspace), else its name.
  String labelOr(String unnamed) => switch ((label?.trim(), name?.trim())) {
    (final String label, _) when label.isNotEmpty => label,
    (_, final String name) when name.isNotEmpty => name,
    _ => unnamed,
  };
}

/// `GET /mcp/accounts`: `mine` for everyone; `shared` and other members'
/// own (`members`) for admins only, absent for anyone else.
class McpAccounts {
  McpAccounts(McpJson json)
    : mine = _accounts(json['mine']) ?? const [],
      shared = _accounts(json['shared']),
      members = _accounts(json['members']),
      personalAccounts = json['personalAccounts'] == true;

  static List<McpAccount>? _accounts(Object? value) =>
      value is List ? mcpRows(value).map(McpAccount.new).toList() : null;

  final List<McpAccount> mine;
  final List<McpAccount>? shared, members;
  final bool personalAccounts;

  bool get empty =>
      mine.isEmpty && (shared?.isEmpty ?? true) && (members?.isEmpty ?? true);

  /// Apps where some Agent uses a member's own working account, so a team
  /// default's "All agents" isn't everyone (`appsWithOwnAccountsInUse`).
  Set<String> get appsWithOwnAccountsInUse => {
    for (final row in [...mine, ...?members])
      if (row.kind == McpAccountKind.personal &&
          row.status == 'ready' &&
          row.agents.isNotEmpty)
        row.appId,
  };
}

/// The personal account given to an Agent (`McpAppAccountAgent.personalAccount`).
typedef McpPersonalGrant = ({
  bool isViewer,
  String? ownerDisplayName,
  String? connectionId,
  bool usable,
});

/// The team account an Agent is pinned to (admins only).
typedef McpSharedPin = ({String connectionId, String? name, String? label});

/// One Agent the viewer can find, as `GET /mcp/apps/:id/account-agents`
/// answers it (`McpAppAccountAgent`).
class McpAccountAgent {
  McpAccountAgent(McpJson json)
    : agentId = json['agentId'] as String,
      inExternalChannels = json['inExternalChannels'] == true,
      appExplicitlyOff = json['appExplicitlyOff'] == true,
      appEnabled = json['appEnabled'] == true,
      personal = switch (json['personalAccount']) {
        final Map<dynamic, dynamic> grant => (
          isViewer: grant['isViewer'] == true,
          ownerDisplayName: grant['ownerDisplayName'] as String?,
          connectionId: grant['connectionId'] as String?,
          // Absent from older servers: usable.
          usable: grant['usable'] != false,
        ),
        _ => null,
      },
      sharedPin = switch (json['sharedPin']) {
        {'connectionId': final String id} && final Map<dynamic, dynamic> pin =>
          (
            connectionId: id,
            name: pin['name'] as String?,
            label: pin['label'] as String?,
          ),
        _ => null,
      };

  final String agentId;
  final bool inExternalChannels, appExplicitlyOff, appEnabled;
  final McpPersonalGrant? personal;
  final McpSharedPin? sharedPin;
}

/// Another account an Agent uses now, instead of the one being edited.
sealed class McpElsewhere {
  const McpElsewhere();
}

final class McpElsewherePersonal extends McpElsewhere {
  const McpElsewherePersonal(this.grant);
  final McpPersonalGrant grant;
}

final class McpElsewhereShared extends McpElsewhere {
  const McpElsewhereShared(this.name);
  final String? name;
}

/// What an account's agent picker shows for one Agent and what choosing it
/// changes (`mcpPickerRow`).
class McpPickerRow {
  factory McpPickerRow(
    McpAccountKind kind,
    String connectionId,
    McpAccountAgent agent,
  ) {
    final personal = agent.personal;
    final shared = kind == McpAccountKind.shared;
    final personalElsewhere =
        personal != null && personal.connectionId != connectionId;
    final pin = shared ? agent.sharedPin : null;
    final pinElsewhere = pin != null && pin.connectionId != connectionId;
    final usable = personal?.usable ?? true;
    final takesPriority = shared && personal != null && usable;
    return McpPickerRow._(
      agent,
      elsewhere: personalElsewhere
          ? McpElsewherePersonal(personal)
          : pin != null && pinElsewhere
          ? McpElsewhereShared(switch ((pin.label?.trim(), pin.name?.trim())) {
              (final String label, _) when label.isNotEmpty => label,
              (_, final String name) when name.isNotEmpty => name,
              _ => null,
            })
          : null,
      personalTakesPriority: takesPriority,
      personalSignedOut: shared && personal != null && !usable,
      pinElsewhere: pinElsewhere,
      blocked: !shared && agent.appExplicitlyOff,
      needsApp: shared && !agent.appEnabled,
      mixed: shared
          ? takesPriority || pinElsewhere
          : personalElsewhere && usable,
    );
  }

  const McpPickerRow._(
    this.agent, {
    required this.elsewhere,
    required this.personalTakesPriority,
    required this.personalSignedOut,
    required this.pinElsewhere,
    required this.blocked,
    required this.needsApp,
    required this.mixed,
  });

  final McpAccountAgent agent;
  final McpElsewhere? elsewhere;
  final bool personalTakesPriority, personalSignedOut, pinElsewhere;

  /// The App is off for the Agent: a personal edit can't choose it.
  final bool blocked;

  /// A shared edit: the Agent doesn't have the App; saving turns it on.
  final bool needsApp;

  /// Half-checked when not chosen: it uses another account now.
  final bool mixed;

  /// A row already chosen can always be unticked, so a grant can be taken
  /// back (`mcpPickerRowLocked`).
  bool locked(bool chosen) => (blocked || personalTakesPriority) && !chosen;
}

/// The chosen Agents that move here, and (a shared edit) those that don't
/// have the App yet (`mcpPickerSummary`, without "All agents": Edit never
/// sets the default).
({List<McpAccountAgent> moved, List<McpAccountAgent> needsEnable})
mcpPickerSummary(
  McpAccountKind kind,
  String connectionId,
  List<McpAccountAgent> agents,
  Set<String> chosen,
) {
  final rows = [
    for (final agent in agents)
      if (chosen.contains(agent.agentId))
        McpPickerRow(kind, connectionId, agent),
  ];
  return (
    moved: [
      for (final row in rows)
        if (kind == McpAccountKind.personal
            ? row.elsewhere is McpElsewherePersonal
            : row.pinElsewhere)
          row.agent,
    ],
    needsEnable: [
      for (final row in rows)
        if (row.needsApp) row.agent,
    ],
  );
}

/// The `/api/mcp` account calls (mcpAccountsApi.ts). A failure is
/// [ManagedMcpAppsApi.request]'s, for the caller to show.
class McpAccountsApi {
  const McpAccountsApi(this.api);

  final ManagedMcpAppsApi api;

  static String _connection(String id) =>
      '/mcp/connections/${Uri.encodeComponent(id)}';

  Future<McpAccounts> accounts() async =>
      McpAccounts(await api.request('GET', '/mcp/accounts'));

  Future<List<McpAccountAgent>> accountAgents(String appId) async => mcpRows(
    (await api.request(
      'GET',
      '${ManagedMcpAppsApi.app(appId)}/account-agents',
    ))['agents'],
  ).map(McpAccountAgent.new).toList();

  /// "Members can connect their own account" (admins). Answers the App view.
  Future<McpJson> setMembersCanConnect(String appId, bool enabled) =>
      api.request(
        'PUT',
        '${ManagedMcpAppsApi.app(appId)}/members-can-connect',
        data: {'enabled': enabled},
      );

  /// Gives the account to exactly these Agents (replace).
  Future<McpJson> setAgents(String connectionId, List<String> agentIds) =>
      api.request(
        'PUT',
        '${_connection(connectionId)}/agents',
        data: {'agentIds': agentIds},
      );

  Future<void> disconnect(String connectionId) =>
      api.request('DELETE', _connection(connectionId));

  /// Signs an account out: its tokens go, the account stays.
  Future<void> signOut(String appId, String connectionId) => api.request(
    'DELETE',
    '${ManagedMcpAppsApi.app(appId)}/connections/'
        '${Uri.encodeComponent(connectionId)}/oauth',
  );

  /// Turns the App on for these Agents, one request each, in order; stops at
  /// the first failure (`ensureMcpAppEnabled`).
  Future<void> enableFor(String appId, Iterable<String> agentIds) async {
    for (final agentId in agentIds) {
      await api.request(
        'PUT',
        '/mcp/agents/${Uri.encodeComponent(agentId)}/assignments/'
            '${Uri.encodeComponent(appId)}',
        data: {'enabled': true},
      );
    }
  }
}
