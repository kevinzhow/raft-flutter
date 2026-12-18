// MCP App accounts in the shared / personal account model (Web v1.71.2
// components/settings/mcpApps/accountModel/mcpAccountModelApi.ts &
// mcpLegacyWriteRetired.ts): the `/api/mcp` routes, wire shapes, and refusal
// classifiers. Thin wrappers over [RaftClient]: failures rethrow as-is so
// callers can inspect [isMcpAccountModelOff], [isMcpSharedAccountConflict],
// [isMcpExclusionStale], and [isMcpLegacyWriteRetired].

import 'package:raft_client/raft_client.dart'
    show RaftApiException, RaftClient, mcpLegacyWriteRetiredCode;

import 'managed_mcp_apps.dart'
    show McpAuthKind, McpJson, mcpObject, mcpRefusalCode, mcpRows;

export 'managed_mcp_apps.dart' show isMcpLegacyWriteRetired, mcpRefusalCode;

/// The refusal code every account-model route answers while the Server flag
/// `mcp_account_model` is off (Web `MCP_ACCOUNT_MODEL_OFF_CODE`).
const mcpAccountModelOffCode = 'managed_mcp_account_model_off';

/// Whether the server answered 404 `managed_mcp_account_model_off` (Web
/// `isMcpAccountModelOff`): fall back to the older accounts UI.
bool isMcpAccountModelOff(Object error) =>
    error is RaftApiException &&
    error.status == 404 &&
    mcpRefusalCode(error) == mcpAccountModelOffCode;

const _otherSharedConflictCodes = {
  mcpLegacyWriteRetiredCode,
  'managed_mcp_app_completion_unavailable',
};

/// Whether a shared account connect/replace hit a concurrent-admin 409 race
/// (Web `isMcpSharedAccountConflict`). Call only for shared connects.
bool isMcpSharedAccountConflict(Object error) {
  if (error is! RaftApiException || error.status != 409) return false;
  final code = mcpRefusalCode(error);
  return code == null || !_otherSharedConflictCodes.contains(code);
}

/// Whether a one-Agent exclusion switch was refused because the target is
/// gone or became an admin's exclusion (Web `isMcpExclusionStale`).
bool isMcpExclusionStale(Object error) {
  if (error is! RaftApiException) return false;
  final code = mcpRefusalCode(error);
  return (error.status == 404 &&
          (code == 'managed_mcp_agent_not_found' ||
              code == 'managed_mcp_exclusion_not_found')) ||
      (error.status == 403 && code == 'managed_mcp_exclusion_forbidden');
}

final _appInLegacyPath = [
  RegExp(r'/mcp/apps/([^/?#]+)'),
  RegExp(r'/mcp/servers/([^/?#]+)'),
  RegExp(r'/mcp/agents/[^/?#]+/assignments/([^/?#]+)'),
];

/// The App an older MCP write was about, extracted from its request path
/// (Web `mcpLegacyWriteAppId`); null when the path doesn't name one.
String? mcpLegacyWriteAppId(String? path) {
  if (path == null || path.isEmpty) return null;
  for (final pattern in _appInLegacyPath) {
    final match = pattern.firstMatch(path);
    final raw = match?.group(1);
    if (raw != null && raw.isNotEmpty) {
      try {
        return Uri.decodeComponent(raw);
      } catch (_) {
        return raw;
      }
    }
  }
  return null;
}

// ── Wire types (mcpAccountModelApi.ts) ──────────────────────────────────

enum McpModelAccountStatus {
  ready,
  needsSignIn;

  static McpModelAccountStatus parse(Object? value) =>
      value == 'needs_sign_in' ? needsSignIn : ready;

  static McpModelAccountStatus? parseNullable(Object? value) => switch (value) {
    'ready' => ready,
    'needs_sign_in' => needsSignIn,
    _ => null,
  };
}

class McpModelUserRef {
  const McpModelUserRef({required this.userId, required this.displayName});

  static McpModelUserRef? parse(Object? value) {
    if (value is! Map) return null;
    final map = mcpObject(value);
    final userId = map['userId'];
    if (userId is! String || userId.isEmpty) return null;
    return McpModelUserRef(
      userId: userId,
      displayName: map['displayName'] as String?,
    );
  }

  final String userId;

  /// Null when the person has no live name (left the server).
  final String? displayName;
}

/// Why an Agent named on a shared account can't use it; null only while active.
enum McpModelSharedAgentBlock { creator, personal, other }

class McpModelSharedAgent {
  const McpModelSharedAgent({
    required this.agentId,
    required this.canTakeOff,
    required this.status,
  });

  static McpModelSharedAgent? parse(Object? value) {
    if (value is! Map) return null;
    final map = mcpObject(value);
    final agentId = map['agentId'];
    if (agentId is! String || agentId.isEmpty) return null;
    return McpModelSharedAgent(
      agentId: agentId,
      canTakeOff: map['canTakeOff'] == true,
      status: map['status'] as String? ?? '',
    );
  }

  final String agentId;
  final bool canTakeOff;

  /// Wire status (`active`, `disabled_by_creator`, `uses_personal`, or future).
  final String status;

  /// Null only while [status] is `active` (Web `mcpSharedAgentBlock`).
  McpModelSharedAgentBlock? get block => switch (status) {
    'active' => null,
    'disabled_by_creator' => McpModelSharedAgentBlock.creator,
    'uses_personal' => McpModelSharedAgentBlock.personal,
    _ => McpModelSharedAgentBlock.other,
  };
}

class McpModelSharedAccount {
  const McpModelSharedAccount({
    required this.accountId,
    required this.isDefault,
    required this.status,
    required this.label,
    required this.signedInBy,
    required this.createdAt,
    required this.canSignIn,
    required this.canRemove,
    required this.agents,
    required this.hiddenAgentCount,
    required this.canEditAgents,
    required this.canMakeDefault,
    required this.removalLeavesWithoutAccount,
  });

  factory McpModelSharedAccount.fromJson(
    McpJson json, {
    bool defaultFallback = false,
  }) => McpModelSharedAccount(
    accountId: '${json['accountId'] ?? ''}',
    isDefault: json.containsKey('isDefault')
        ? json['isDefault'] == true
        : defaultFallback,
    status: McpModelAccountStatus.parse(json['status']),
    label: json['label'] as String?,
    signedInBy: McpModelUserRef.parse(json['signedInBy']),
    createdAt: json['createdAt'] as String? ?? '',
    canSignIn: json['canSignIn'] == true,
    canRemove: json['canRemove'] == true,
    agents: [
      for (final item in mcpRows(json['agents']))
        ?McpModelSharedAgent.parse(item),
    ],
    hiddenAgentCount: _nonNegativeInt(json['hiddenAgentCount']),
    canEditAgents: json['canEditAgents'] == true,
    canMakeDefault: json['canMakeDefault'] == true,
    removalLeavesWithoutAccount: _stringList(
      json['removalLeavesWithoutAccount'],
    ),
  );

  final String accountId;
  final bool isDefault;
  final McpModelAccountStatus status;
  final String? label;
  final McpModelUserRef? signedInBy;
  final String createdAt;
  final bool canSignIn;
  final bool canRemove;
  final List<McpModelSharedAgent> agents;
  final int hiddenAgentCount;
  final bool canEditAgents;
  final bool canMakeDefault;
  final List<String> removalLeavesWithoutAccount;
}

class McpSharedAccountImpact {
  const McpSharedAccountImpact({
    this.changedAccount = 0,
    this.changedAccountAgentIds = const [],
    this.lostAccess = 0,
    this.lostAccessAgentIds = const [],
  });

  static const empty = McpSharedAccountImpact();

  final int changedAccount;
  final List<String> changedAccountAgentIds;
  final int lostAccess;
  final List<String> lostAccessAgentIds;
}

class McpExcludedNamedDropped {
  const McpExcludedNamedDropped({required this.count, required this.agentIds});

  final int count;
  final List<String> agentIds;
}

class McpSharedAccountChange {
  const McpSharedAccountChange({
    required this.accountId,
    required this.dryRun,
    this.previousDefaultAccountId,
    this.hasPreviousDefault = false,
    this.excludedNamedDropped,
    required this.impact,
  });

  static McpSharedAccountChange? parse(Object? data) {
    if (data is! Map) return null;
    final answer = mcpObject(data);
    final impact = mcpObject(answer['impact']);
    final changedIds = _stringList(impact['changedAccountAgentIds']);
    final lostIds = _stringList(impact['lostAccessAgentIds']);
    final droppedRaw = answer['excludedNamedDropped'];
    McpExcludedNamedDropped? dropped;
    if (droppedRaw is Map) {
      final map = mcpObject(droppedRaw);
      final ids = _stringList(map['agentIds']);
      dropped = McpExcludedNamedDropped(
        count: _countAtLeast(map['count'], ids.length),
        agentIds: ids,
      );
    }
    return McpSharedAccountChange(
      accountId: '${answer['accountId'] ?? ''}',
      dryRun: answer['dryRun'] == true,
      hasPreviousDefault: answer.containsKey('previousDefaultAccountId'),
      previousDefaultAccountId: answer['previousDefaultAccountId'] as String?,
      excludedNamedDropped: dropped,
      impact: McpSharedAccountImpact(
        changedAccount: _countAtLeast(
          impact['changedAccount'],
          changedIds.length,
        ),
        changedAccountAgentIds: changedIds,
        lostAccess: _countAtLeast(impact['lostAccess'], lostIds.length),
        lostAccessAgentIds: lostIds,
      ),
    );
  }

  final String accountId;
  final bool dryRun;
  final bool hasPreviousDefault;
  final String? previousDefaultAccountId;
  final McpExcludedNamedDropped? excludedNamedDropped;
  final McpSharedAccountImpact impact;
}

/// Why an Agent can't use a personal account given to it; null only while active.
enum McpModelGivenAgentBlock { admin, creator, other }

class McpModelPersonalAgent {
  const McpModelPersonalAgent({
    required this.agentId,
    required this.canTakeBack,
    required this.status,
  });

  static McpModelPersonalAgent? parse(Object? value) {
    if (value is! Map) return null;
    final map = mcpObject(value);
    final agentId = map['agentId'];
    if (agentId is! String || agentId.isEmpty) return null;
    return McpModelPersonalAgent(
      agentId: agentId,
      canTakeBack: map['canTakeBack'] == true,
      status: map['status'] as String? ?? '',
    );
  }

  final String agentId;
  final bool canTakeBack;

  /// Wire status (`active`, `disabled_by_admin`, `disabled_by_creator`, ...).
  final String status;

  /// Null only while [status] is `active` (Web `mcpGivenAgentBlock`).
  McpModelGivenAgentBlock? get block => switch (status) {
    'active' => null,
    'disabled_by_admin' => McpModelGivenAgentBlock.admin,
    'disabled_by_creator' => McpModelGivenAgentBlock.creator,
    _ => McpModelGivenAgentBlock.other,
  };
}

class McpModelPersonalAccount {
  const McpModelPersonalAccount({
    required this.accountId,
    required this.isMine,
    required this.owner,
    required this.label,
    required this.status,
    required this.agents,
    required this.canEdit,
    required this.canSignIn,
    required this.canRemove,
  });

  factory McpModelPersonalAccount.fromJson(McpJson json) =>
      McpModelPersonalAccount(
        accountId: '${json['accountId'] ?? ''}',
        isMine: json['isMine'] == true,
        owner:
            McpModelUserRef.parse(json['owner']) ??
            const McpModelUserRef(userId: '', displayName: null),
        label: json['label'] as String?,
        status: McpModelAccountStatus.parse(json['status']),
        agents: [
          for (final item in mcpRows(json['agents']))
            ?McpModelPersonalAgent.parse(item),
        ],
        canEdit: json['canEdit'] == true,
        canSignIn: json['canSignIn'] == true,
        canRemove: json['canRemove'] == true,
      );

  final String accountId;
  final bool isMine;
  final McpModelUserRef owner;
  final String? label;
  final McpModelAccountStatus status;
  final List<McpModelPersonalAgent> agents;
  final bool canEdit;
  final bool canSignIn;
  final bool canRemove;
}

enum McpExclusionSetBy {
  admin,
  creator;

  static McpExclusionSetBy? parse(Object? value) => switch (value) {
    'admin' => admin,
    'creator' => creator,
    _ => null,
  };
}

/// Which account an Agent uses for an App (Web `McpModelAgentUses`). An
/// unknown kind or reason parses as [McpModelAgentUsesUnknown] rather than
/// crashing so newer servers degrade cleanly.
sealed class McpModelAgentUses {
  const McpModelAgentUses();

  static McpModelAgentUses parse(Object? value) {
    if (value is! Map) return const McpModelAgentUsesUnknown('');
    final map = mcpObject(value);
    final kind = map['kind'] as String? ?? '';
    return switch (kind) {
      'shared' => McpModelAgentUsesShared(
        accountId: map['accountId'] as String?,
        isDefault: map.containsKey('isDefault')
            ? map['isDefault'] == true
            : true,
        legacyPin: map['legacyPin'] == true,
        label: map['label'] as String?,
      ),
      'personal' => McpModelAgentUsesPersonal(
        accountId: '${map['accountId'] ?? ''}',
        ownerUserId: map['ownerUserId'] as String?,
        ownerDisplayName: map['ownerDisplayName'] as String?,
      ),
      'none' => McpModelAgentUsesNone(
        reason: map['reason'] as String? ?? 'excluded',
        setBy: McpExclusionSetBy.parse(map['setBy']),
      ),
      'no_sign_in' => const McpModelAgentUsesNoSignIn(),
      _ => McpModelAgentUsesUnknown(kind),
    };
  }
}

final class McpModelAgentUsesShared extends McpModelAgentUses {
  const McpModelAgentUsesShared({
    this.accountId,
    this.isDefault = true,
    this.legacyPin = false,
    this.label,
  });

  final String? accountId;
  final bool isDefault;
  final bool legacyPin;
  final String? label;
}

final class McpModelAgentUsesPersonal extends McpModelAgentUses {
  const McpModelAgentUsesPersonal({
    required this.accountId,
    required this.ownerUserId,
    required this.ownerDisplayName,
  });

  final String accountId;
  final String? ownerUserId;
  final String? ownerDisplayName;
}

final class McpModelAgentUsesNone extends McpModelAgentUses {
  const McpModelAgentUsesNone({required this.reason, this.setBy});

  /// `excluded`, `no_shared_account`, `app_disabled`, or a future server value.
  final String reason;
  final McpExclusionSetBy? setBy;
}

final class McpModelAgentUsesNoSignIn extends McpModelAgentUses {
  const McpModelAgentUsesNoSignIn();
}

final class McpModelAgentUsesUnknown extends McpModelAgentUses {
  const McpModelAgentUsesUnknown(this.kind);

  final String kind;
}

class McpModelExclusion {
  const McpModelExclusion({
    required this.agentId,
    required this.setBy,
    this.creatorOff = false,
    this.adminExcluded = false,
  });

  static McpModelExclusion? parse(Object? value) {
    if (value is! Map) return null;
    final map = mcpObject(value);
    final agentId = map['agentId'];
    final setBy = McpExclusionSetBy.parse(map['setBy']);
    if (agentId is! String || agentId.isEmpty || setBy == null) return null;
    return McpModelExclusion(
      agentId: agentId,
      setBy: setBy,
      creatorOff: map['creatorOff'] == true,
      adminExcluded: map['adminExcluded'] == true,
    );
  }

  final String agentId;
  final McpExclusionSetBy setBy;
  final bool creatorOff;
  final bool adminExcluded;
}

class McpModelAgent {
  const McpModelAgent({
    required this.agentId,
    required this.excluded,
    required this.uses,
    required this.status,
    this.creatorOff = false,
    this.adminExcluded = false,
  });

  static McpModelAgent? parse(Object? value) {
    if (value is! Map) return null;
    final map = mcpObject(value);
    final agentId = map['agentId'];
    if (agentId is! String || agentId.isEmpty) return null;
    return McpModelAgent(
      agentId: agentId,
      excluded: map['excluded'] == true,
      uses: McpModelAgentUses.parse(map['uses']),
      status: McpModelAccountStatus.parseNullable(map['status']),
      creatorOff: map['creatorOff'] == true,
      adminExcluded: map['adminExcluded'] == true,
    );
  }

  final String agentId;
  final bool excluded;
  final McpModelAgentUses uses;

  /// Null when wire status is `'none'` (no account).
  final McpModelAccountStatus? status;
  final bool creatorOff;
  final bool adminExcluded;
}

typedef McpModelTool = ({String name, String? description});

enum McpModelToolsSource { app, ownAccount }

sealed class McpModelTools {
  const McpModelTools();

  static McpModelTools parse(Object? value) {
    if (value is! Map) return const McpModelToolsUnknown();
    final map = mcpObject(value);
    if (map['known'] != true) return const McpModelToolsUnknown();
    final items = <McpModelTool>[
      for (final row in mcpRows(map['items']))
        if (row['name'] case final String name)
          (name: name, description: row['description'] as String?),
    ];
    return McpModelToolsKnown(
      items: items,
      source: map['source'] == 'own_account'
          ? McpModelToolsSource.ownAccount
          : McpModelToolsSource.app,
    );
  }
}

final class McpModelToolsUnknown extends McpModelTools {
  const McpModelToolsUnknown();
}

final class McpModelToolsKnown extends McpModelTools {
  const McpModelToolsKnown({
    required this.items,
    this.source = McpModelToolsSource.app,
  });

  final List<McpModelTool> items;
  final McpModelToolsSource source;
}

typedef McpModelCan = ({
  bool connectShared,
  bool connectPersonal,
  bool manageExclusions,
  bool addShared,
});

/// `GET /mcp/apps/:appId/accounts` (Web `McpModelAccountsView`).
class McpModelAccountsView {
  const McpModelAccountsView({
    required this.appId,
    required this.authMode,
    required this.membersCanConnect,
    required this.can,
    required this.tools,
    required this.excludedAgentIds,
    required this.exclusions,
    required this.shared,
    required this.sharedAccounts,
    required this.personal,
    required this.agents,
  });

  factory McpModelAccountsView.fromJson(McpJson json) {
    final canMap = mcpObject(json['can']);
    final sharedRaw = json['shared'];
    final hasSharedList = json['sharedAccounts'] is List;
    return McpModelAccountsView(
      appId: '${json['appId'] ?? ''}',
      authMode: McpAuthKind.parse(json['authMode']),
      membersCanConnect: json['membersCanConnect'] == true,
      can: (
        connectShared: canMap['connectShared'] == true,
        connectPersonal: canMap['connectPersonal'] == true,
        manageExclusions: canMap['manageExclusions'] == true,
        addShared: canMap['addShared'] == true,
      ),
      tools: McpModelTools.parse(json['tools']),
      excludedAgentIds: _stringList(json['excludedAgentIds']),
      exclusions: [
        for (final item in mcpRows(json['exclusions']))
          ?McpModelExclusion.parse(item),
      ],
      shared: sharedRaw is Map
          ? McpModelSharedAccount.fromJson(
              mcpObject(sharedRaw),
              defaultFallback: true,
            )
          : null,
      sharedAccounts: hasSharedList
          ? [
              for (final item in mcpRows(json['sharedAccounts']))
                McpModelSharedAccount.fromJson(item),
            ]
          : null,
      personal: [
        for (final item in mcpRows(json['personal']))
          McpModelPersonalAccount.fromJson(item),
      ],
      agents: [
        for (final item in mcpRows(json['agents'])) ?McpModelAgent.parse(item),
      ],
    );
  }

  final String appId;
  final McpAuthKind authMode;
  final bool membersCanConnect;
  final McpModelCan can;
  final McpModelTools tools;
  final List<String> excludedAgentIds;
  final List<McpModelExclusion> exclusions;
  final McpModelSharedAccount? shared;

  /// Null when an older server did not send `sharedAccounts` (read [shared]).
  final List<McpModelSharedAccount>? sharedAccounts;
  final List<McpModelPersonalAccount> personal;
  final List<McpModelAgent> agents;
}

class McpNotGiven {
  const McpNotGiven({required this.agentId, required this.reason});

  static McpNotGiven? parse(Object? value) {
    if (value is! Map) return null;
    final map = mcpObject(value);
    final agentId = map['agentId'];
    if (agentId is! String || agentId.isEmpty) return null;
    return McpNotGiven(agentId: agentId, reason: '${map['reason'] ?? ''}');
  }

  final String agentId;
  final String reason;
}

class McpGiveOutcome {
  const McpGiveOutcome({required this.given, required this.notGiven});

  factory McpGiveOutcome.parse(Object? value) {
    final map = mcpObject(value);
    return McpGiveOutcome(
      given: _stringList(map['given']),
      notGiven: [
        for (final item in mcpRows(map['notGiven'])) ?McpNotGiven.parse(item),
      ],
    );
  }

  final List<String> given;
  final List<McpNotGiven> notGiven;
}

class McpPutAccountAgentsResult {
  const McpPutAccountAgentsResult({
    required this.outcome,
    required this.removed,
  });

  final McpGiveOutcome outcome;
  final List<String> removed;
}

class McpModelSignInStart {
  const McpModelSignInStart({
    required this.attemptId,
    this.connectionId,
    this.accountId,
    this.authorizationUrl,
    this.launchUrl,
  });

  factory McpModelSignInStart.fromJson(McpJson json) => McpModelSignInStart(
    attemptId: '${json['attemptId'] ?? ''}',
    connectionId: json['connectionId'] as String?,
    accountId: json['accountId'] as String?,
    authorizationUrl: json['authorizationUrl'] as String?,
    launchUrl: json['launchUrl'] as String?,
  );

  final String attemptId;
  final String? connectionId;
  final String? accountId;
  final String? authorizationUrl;
  final String? launchUrl;
}

sealed class McpModelCreateResult {
  const McpModelCreateResult();

  static McpModelCreateResult parse(McpJson json) {
    if (json['attemptId'] is String) {
      return McpModelCreateSignIn(McpModelSignInStart.fromJson(json));
    }
    return McpModelCreateReady('${json['accountId'] ?? ''}');
  }
}

final class McpModelCreateSignIn extends McpModelCreateResult {
  const McpModelCreateSignIn(this.start);
  final McpModelSignInStart start;
}

final class McpModelCreateReady extends McpModelCreateResult {
  const McpModelCreateReady(this.accountId);
  final String accountId;
}

typedef McpModelAppSummary = ({String id, String name, String? logoUrl});

McpModelAppSummary _appSummary(Object? value) {
  final map = mcpObject(value);
  return (
    id: '${map['id'] ?? ''}',
    name: '${map['name'] ?? ''}',
    logoUrl: map['logoUrl'] as String?,
  );
}

/// `GET /mcp/me/accounts` (Web `McpModelMyAccount`).
class McpModelMyAccount {
  const McpModelMyAccount({
    required this.app,
    required this.accountId,
    required this.label,
    required this.status,
    required this.agentIds,
  });

  factory McpModelMyAccount.fromJson(McpJson json) => McpModelMyAccount(
    app: _appSummary(json['app']),
    accountId: '${json['accountId'] ?? ''}',
    label: json['label'] as String?,
    status: McpModelAccountStatus.parse(json['status']),
    agentIds: _stringList(json['agentIds']),
  );

  final McpModelAppSummary app;
  final String accountId;
  final String? label;
  final McpModelAccountStatus status;
  final List<String> agentIds;
}

/// `GET /mcp/agents/:agentId/apps` (Web `McpModelAgentApp`).
class McpModelAgentApp {
  const McpModelAgentApp({
    required this.appId,
    required this.app,
    required this.uses,
    required this.status,
    this.canExclude = false,
    this.canUnexclude = false,
    this.excluded,
    this.setBy,
    this.creatorOff = false,
    this.adminExcluded = false,
  });

  factory McpModelAgentApp.fromJson(McpJson json) => McpModelAgentApp(
    appId: '${json['appId'] ?? ''}',
    app: _appSummary(json['app']),
    uses: McpModelAgentUses.parse(json['uses']),
    status: McpModelAccountStatus.parseNullable(json['status']),
    canExclude: json['canExclude'] == true,
    canUnexclude: json['canUnexclude'] == true,
    excluded: json['excluded'] is bool ? json['excluded'] as bool : null,
    setBy: McpExclusionSetBy.parse(json['setBy']),
    creatorOff: json['creatorOff'] == true,
    adminExcluded: json['adminExcluded'] == true,
  );

  final String appId;
  final McpModelAppSummary app;
  final McpModelAgentUses uses;
  final McpModelAccountStatus? status;
  final bool canExclude;
  final bool canUnexclude;
  final bool? excluded;
  final McpExclusionSetBy? setBy;
  final bool creatorOff;
  final bool adminExcluded;
}

// ── Thin API client (mcpAccountModelApi.ts) ─────────────────────────────

class McpAccountModelApi {
  const McpAccountModelApi(this.client);

  final RaftClient client;

  static String _enc(String id) => Uri.encodeComponent(id);

  /// `GET /mcp/apps/:appId/accounts`.
  Future<McpModelAccountsView> fetchAccounts(String appId) async {
    final raw = await client.request(
      'GET',
      '/mcp/apps/${_enc(appId)}/accounts',
    );
    return McpModelAccountsView.fromJson(mcpObject(raw));
  }

  /// `PUT /mcp/apps/:appId/exclusions` (full set of excluded Agents, admins).
  Future<List<String>> putExclusions(
    String appId,
    List<String> agentIds,
  ) async {
    final raw = await client.request(
      'PUT',
      '/mcp/apps/${_enc(appId)}/exclusions',
      data: {'agentIds': agentIds},
    );
    return _stringList(mcpObject(raw)['excludedAgentIds']);
  }

  /// `POST /mcp/apps/:appId/accounts`.
  Future<McpModelCreateResult> createAccount(
    String appId, {
    required String kind,
    List<String>? agentIds,
    Map<String, String>? headers,
    bool? add,
    String? accountId,
    Map<String, dynamic>? appCompletion,
  }) async {
    final body = <String, dynamic>{
      'kind': kind,
      'agentIds': ?agentIds,
      'headers': ?headers,
      'add': ?add,
      'accountId': ?accountId,
      'appCompletion': ?appCompletion,
    };
    final raw = await client.request(
      'POST',
      '/mcp/apps/${_enc(appId)}/accounts',
      data: body,
    );
    return McpModelCreateResult.parse(mcpObject(raw));
  }

  /// `PUT /mcp/accounts/:accountId/agents`.
  Future<McpPutAccountAgentsResult> putAccountAgents(
    String accountId,
    List<String> agentIds,
  ) async {
    final raw = mcpObject(
      await client.request(
        'PUT',
        '/mcp/accounts/${_enc(accountId)}/agents',
        data: {'agentIds': agentIds},
      ),
    );
    return McpPutAccountAgentsResult(
      outcome: McpGiveOutcome.parse(raw),
      removed: _stringList(raw['removed']),
    );
  }

  /// `PUT /mcp/apps/:appId/exclusions/:agentId`.
  Future<void> putAgentExclusion(String appId, String agentId) async {
    await client.request(
      'PUT',
      '/mcp/apps/${_enc(appId)}/exclusions/${_enc(agentId)}',
      data: const <String, dynamic>{},
    );
  }

  /// `DELETE /mcp/apps/:appId/exclusions/:agentId`.
  Future<void> deleteAgentExclusion(String appId, String agentId) async {
    await client.request(
      'DELETE',
      '/mcp/apps/${_enc(appId)}/exclusions/${_enc(agentId)}',
    );
  }

  /// `DELETE /mcp/accounts/:accountId/agents/:agentId`.
  Future<void> deleteAccountAgent(String accountId, String agentId) async {
    await client.request(
      'DELETE',
      '/mcp/accounts/${_enc(accountId)}/agents/${_enc(agentId)}',
    );
  }

  /// `DELETE /mcp/accounts/:accountId(?dryRun=1)`. Personal returns null.
  Future<McpSharedAccountChange?> deleteAccount(
    String accountId, {
    bool dryRun = false,
  }) async {
    final raw = await client.request(
      'DELETE',
      '/mcp/accounts/${_enc(accountId)}',
      query: dryRun ? const {'dryRun': '1'} : null,
    );
    return McpSharedAccountChange.parse(raw);
  }

  /// `PUT /mcp/accounts/:accountId/default(?dryRun=1)`.
  Future<McpSharedAccountChange> putDefaultAccount(
    String accountId, {
    bool dryRun = false,
  }) async {
    final raw = await client.request(
      'PUT',
      '/mcp/accounts/${_enc(accountId)}/default',
      query: dryRun ? const {'dryRun': '1'} : null,
      data: const <String, dynamic>{},
    );
    return McpSharedAccountChange.parse(raw) ??
        McpSharedAccountChange(
          accountId: accountId,
          dryRun: dryRun,
          impact: McpSharedAccountImpact.empty,
        );
  }

  /// `POST /mcp/accounts/:accountId/sign-in`.
  Future<McpModelSignInStart> startSignIn(
    String accountId, {
    Map<String, dynamic>? appCompletion,
  }) async {
    final raw = await client.request(
      'POST',
      '/mcp/accounts/${_enc(accountId)}/sign-in',
      data: appCompletion != null
          ? {'appCompletion': appCompletion}
          : const <String, dynamic>{},
    );
    return McpModelSignInStart.fromJson(mcpObject(raw));
  }

  /// `GET /mcp/me/accounts`.
  Future<List<McpModelMyAccount>> fetchMyAccounts() async {
    final raw = await client.request('GET', '/mcp/me/accounts');
    return [for (final row in mcpRows(raw)) McpModelMyAccount.fromJson(row)];
  }

  /// `GET /mcp/agents/:agentId/apps`.
  Future<List<McpModelAgentApp>> fetchAgentApps(String agentId) async {
    final raw = await client.request(
      'GET',
      '/mcp/agents/${_enc(agentId)}/apps',
    );
    return [for (final row in mcpRows(raw)) McpModelAgentApp.fromJson(row)];
  }

  /// `PUT /mcp/apps/:appId/members-can-connect` (`{enabled}`).
  Future<void> putMembersCanConnect(String appId, bool enabled) async {
    await client.request(
      'PUT',
      '/mcp/apps/${_enc(appId)}/members-can-connect',
      data: {'enabled': enabled},
    );
  }
}

List<String> _stringList(Object? value) =>
    value is List ? value.whereType<String>().toList() : const [];

int _nonNegativeInt(Object? value) => value is int && value >= 0 ? value : 0;

int _countAtLeast(Object? value, int minimum) =>
    value is int && value >= minimum ? value : minimum;
