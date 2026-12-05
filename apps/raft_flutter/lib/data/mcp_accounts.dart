// MCP App accounts (RFC 087), as Web 1.45 reads and writes them:
// mcpAccountsApi.ts (the `/api/mcp` account calls), mcpAppApi.ts (their
// views), authorizedAccountsView.ts and mcpAccountAgentRows.ts (how a row and
// an account's agent picker read them). Pure apart from [McpAccountsApi].
import 'package:raft_client/raft_client.dart' show RaftApiException;
import 'package:raft_ui/raft_ui.dart' show RaftUserError;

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

  /// The viewer's accounts. A server older than 1.45 has no such route (404):
  /// that is accounts off, not a failure.
  Future<McpAccounts> accounts() async {
    try {
      return McpAccounts(
        mcpObject(await api.client.request('GET', '/mcp/accounts')),
      );
    } on RaftApiException catch (error) {
      if (error.status == 404) return McpAccounts(const {});
      if (error.status == 401 || error.status == 403) rethrow;
      throw RaftUserError(mcpAppError(error));
    }
  }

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

  /// Gives the account to one more Agent, taking nobody away.
  Future<McpJson> addAgent(String connectionId, String agentId) => api.request(
    'PUT',
    '${_connection(connectionId)}/agents/${Uri.encodeComponent(agentId)}',
  );

  /// Takes one Agent off the account, every other Agent left as it is. A
  /// 404 is that account (or its Agent) gone: nothing left to take back.
  Future<void> removeAgent(String connectionId, String agentId) async {
    try {
      await api.client.request(
        'DELETE',
        '${_connection(connectionId)}/agents/${Uri.encodeComponent(agentId)}',
      );
    } on RaftApiException catch (error) {
      if (error.status == 404) return;
      if (error.status == 401 || error.status == 403) rethrow;
      throw RaftUserError(mcpAppError(error));
    }
  }

  Future<void> disconnect(String connectionId) =>
      api.request('DELETE', _connection(connectionId));

  /// Signs an account out: its tokens go, the account stays.
  Future<void> signOut(String appId, String connectionId) => api.request(
    'DELETE',
    '${ManagedMcpAppsApi.app(appId)}/connections/'
        '${Uri.encodeComponent(connectionId)}/oauth',
  );

  /// Turns the App on for one Agent (`ensureMcpAppEnabled` sends one of these
  /// per Agent, in order). The caller checks before each that its page still
  /// shows the server it was opened for.
  Future<McpJson> enable(String appId, String agentId) => api.request(
    'PUT',
    '/mcp/agents/${Uri.encodeComponent(agentId)}/assignments/'
        '${Uri.encodeComponent(appId)}',
    data: {'enabled': true},
  );
}

/// One choice of which account ONE Agent uses for an App, while the Server's
/// accounts are on (Web 1.45 mcpAgentAccountChoices.ts `McpAgentAccountChoice`).
sealed class McpAgentChoice {
  const McpAgentChoice(this.key);

  /// Stable across reads of the view: the radio value.
  final String key;
}

/// A server manager's team account: the App's default ([allAgents], the
/// Agent follows it) or another one (the Agent is pinned to it).
final class McpAgentChoiceShared extends McpAgentChoice {
  McpAgentChoiceShared(this.option)
    : super(
        option['allAgents'] == true
            ? 'default'
            : 'pin:${option['connectionId']}',
      );
  final McpJson option;
  bool get allAgents => option['allAgents'] == true;
}

/// Anyone else's team account: whatever the admins set, never named.
final class McpAgentChoiceTeam extends McpAgentChoice {
  const McpAgentChoiceTeam() : super('shared');
}

/// The viewer's own account, given to this Agent.
final class McpAgentChoicePersonal extends McpAgentChoice {
  McpAgentChoicePersonal(this.option)
    : super('personal:${option['connectionId']}');
  final McpJson option;
}

/// Someone else's own account the Agent uses now: shown, never offered.
final class McpAgentChoiceCurrent extends McpAgentChoice {
  const McpAgentChoiceCurrent() : super('current');
}

/// A new sign-in of one kind (opens Raft Web).
final class McpAgentChoiceNew extends McpAgentChoice {
  McpAgentChoiceNew(this.kind) : super('new:${kind.name}');
  final McpAccountKind kind;
}

/// What saving a choice writes, in order (`McpAgentAccountStep`).
sealed class McpAgentStep {
  const McpAgentStep();
}

/// `PUT /mcp/agents/:agentId/assignments/:appId`.
final class McpAgentAssign extends McpAgentStep {
  const McpAgentAssign(this.body);
  final McpJson body;
}

/// Gives the account to this Agent, taking nobody away.
final class McpAgentGive extends McpAgentStep {
  const McpAgentGive(this.connectionId);
  final String connectionId;
}

/// Takes this Agent off the viewer's own account, nothing else.
final class McpAgentTakeBack extends McpAgentStep {
  const McpAgentTakeBack(this.connectionId);
  final String connectionId;
}

/// Why a choice can't be picked now (`McpAgentAccountBlock`), as words on
/// the row.
enum McpAgentBlock { notReady, ownerFirst, noShared, sharedBroken, noChange }

/// Which account an Agent uses and what the viewer may give it, from
/// `GET /mcp/servers/:id/connection-authorization` while it carries
/// `options` (`mcpAgentAccountModel`). For an Agent that has the App: the
/// grant flow keeps its own choices.
class McpAgentAccountModel {
  factory McpAgentAccountModel(
    McpJson view, {
    required String agentId,
    required String? viewerUserId,
  }) {
    final options = mcpObject(view['options']);
    final personal = mcpObject(options['personal']);
    final shared = options['shared'] is Map
        ? mcpObject(options['shared'])
        : null;
    final account = view['account'] is Map ? mcpObject(view['account']) : null;
    final oauth = (mcpObject(view['app'])['authKind'] ?? 'oauth') == 'oauth';
    final canPin = view['viewerRole'] == 'server_manager' && shared != null;
    final own = mcpRows(personal['connections']);
    final ownCurrent = own
        .where(
          (option) => (option['agentIds'] as List? ?? []).contains(agentId),
        )
        .firstOrNull;
    final otherPersonalCurrent =
        account?['kind'] == 'personal' &&
        ownCurrent == null &&
        !(viewerUserId != null && account?['ownerUserId'] == viewerUserId);
    final choices = <McpAgentChoice>[
      if (canPin)
        for (final option in mcpRows(shared['connections']))
          McpAgentChoiceShared(option)
      else
        const McpAgentChoiceTeam(),
      if (otherPersonalCurrent) const McpAgentChoiceCurrent(),
      for (final option in own) McpAgentChoicePersonal(option),
      if (oauth && personal['canConnectPersonal'] == true)
        McpAgentChoiceNew(McpAccountKind.personal),
      if (oauth && canPin && shared['canConnectShared'] == true)
        McpAgentChoiceNew(McpAccountKind.shared),
    ];
    String? initial() {
      if (ownCurrent != null) return 'personal:${ownCurrent['connectionId']}';
      if (otherPersonalCurrent) return 'current';
      if (account?['kind'] != 'shared') return null;
      if (!canPin) return 'shared';
      bool has(String key) => choices.any((choice) => choice.key == key);
      final binding = mcpObject(view['binding']);
      if (binding['present'] != true) return has('default') ? 'default' : null;
      final pin = 'pin:${binding['connectionId']}';
      return binding['connectionId'] != null && has(pin) ? pin : null;
    }

    return McpAgentAccountModel._(
      view,
      choices: choices,
      initial: initial(),
      canEnable: view['viewerRole'] != 'observer',
      canPin: canPin,
      ownCurrent: ownCurrent,
      otherPersonalCurrent: otherPersonalCurrent,
    );
  }

  McpAgentAccountModel._(
    this.view, {
    required this.choices,
    required this.initial,
    required this.canEnable,
    required this.canPin,
    required this.ownCurrent,
    required this.otherPersonalCurrent,
  });

  final McpJson view;
  final List<McpAgentChoice> choices;
  final String? initial;

  /// May turn the App on (its creator or an admin): every shared write says
  /// `enabled: true`, so an Agent with the App only through a personal grant
  /// keeps it.
  final bool canEnable;

  /// May choose a team account (a server manager).
  final bool canPin;

  /// The viewer's own account given to the Agent.
  final McpJson? ownCurrent;

  /// Someone else's own account is what the Agent uses now.
  final bool otherPersonalCurrent;

  /// What saving [choice] writes: a shared write first and the viewer's own
  /// account taken back after, so a refused write leaves the Agent on the
  /// account it had (`mcpAgentAccountSteps`, the App on).
  List<McpAgentStep> steps(McpAgentChoice choice) {
    final enable = {if (canEnable) 'enabled': true};
    final takeBack = [
      if (ownCurrent?['connectionId'] case final String id)
        McpAgentTakeBack(id),
    ];
    return switch (choice) {
      McpAgentChoiceShared(:final option, :final allAgents) => [
        McpAgentAssign({
          'connectionId': allAgents ? null : option['connectionId'],
          ...enable,
        }),
        ...takeBack,
      ],
      McpAgentChoiceTeam() => [
        if (canEnable) const McpAgentAssign({'enabled': true}),
        ...takeBack,
      ],
      McpAgentChoicePersonal(:final option) => [
        McpAgentGive('${option['connectionId']}'),
      ],
      McpAgentChoiceCurrent() || McpAgentChoiceNew() => const [],
    };
  }

  /// Why [choice] can't be picked now (`mcpAgentAccountBlock`).
  McpAgentBlock? block(McpAgentChoice choice) {
    if (choice is McpAgentChoiceCurrent) return null;
    final sharedChoice = switch (choice) {
      McpAgentChoiceShared() || McpAgentChoiceTeam() => true,
      McpAgentChoiceNew(:final kind) => kind == McpAccountKind.shared,
      _ => false,
    };
    if (sharedChoice && otherPersonalCurrent) return McpAgentBlock.ownerFirst;
    final option = switch (choice) {
      McpAgentChoiceShared(:final option) ||
      McpAgentChoicePersonal(:final option) => option,
      _ => null,
    };
    if (option != null &&
        option['status'] != 'ready' &&
        choice.key != initial) {
      return McpAgentBlock.notReady;
    }
    if (choice is McpAgentChoiceTeam &&
        view['viewerRole'] != 'observer' &&
        ownCurrent == null) {
      final defaultCandidate = mcpRows(view['candidates'])
          .where((row) => row['isServerDefault'] == true)
          .firstOrNull;
      if (mcpObject(view['binding'])['present'] == true) {
        if (view['account'] == null) return McpAgentBlock.sharedBroken;
      } else if (defaultCandidate == null) {
        return McpAgentBlock.noShared;
      } else if (defaultCandidate['status'] != 'ready') {
        return McpAgentBlock.notReady;
      }
    }
    if (choice is! McpAgentChoiceNew &&
        choice.key != initial &&
        steps(choice).isEmpty) {
      return McpAgentBlock.noChange;
    }
    return null;
  }
}
