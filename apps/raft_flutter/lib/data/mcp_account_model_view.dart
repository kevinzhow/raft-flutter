// Pure view-model logic for the MCP shared / personal account model (Web
// v1.71.2 components/settings/mcpApps/accountModel/mcpAccountModelView.ts &
// mcpLegacyWriteRetired.ts): ordering, connect capabilities, fallback after
// removal, shared-account identity, shared-change impact plans, and deep-link
// location building. Zero UI/widget dependencies.

import 'managed_mcp_apps.dart' show McpAuthKind;
import 'mcp_account_model.dart';

/// Query parameter naming the MCP App opened on the Apps page (`?mcp_app=`).
const mcpModelAppParam = 'mcp_app';

/// Query parameter naming the account row highlighted on the App's Accounts
/// (`shared`, or a personal account's id; Web `MCP_MODEL_ACCOUNT_PARAM`).
const mcpModelAccountParam = 'mcp_account';

/// More personal accounts than this fold into a "more people's accounts" row.
const mcpModelPersonalShown = 5;

/// Past this many names an impact list folds to the first two + count.
const mcpModelImpactNamesShown = 5;

/// The Apps page location for [appId] on [serverSlug] (Web
/// `mcpModelAccountsPath`), optionally targeting [account].
Uri mcpModelAccountsLocation(
  String? serverSlug, {
  String? appId,
  String? account,
}) {
  final slug = serverSlug?.trim();
  final path = slug != null && slug.isNotEmpty
      ? '/s/${Uri.encodeComponent(slug)}/apps'
      : '/apps';
  final query = <String, String>{
    if (appId != null && appId.isNotEmpty) mcpModelAppParam: appId,
    if (account != null && account.isNotEmpty) mcpModelAccountParam: account,
  };
  return Uri(path: path, queryParameters: query.isEmpty ? null : query);
}

/// The App's shared accounts: the default first, then the others oldest
/// `createdAt` first (Web `mcpModelSharedAccounts`). An older answer with no
/// `sharedAccounts` list reads as its single [McpModelAccountsView.shared].
List<McpModelSharedAccount> mcpModelSharedAccounts(McpModelAccountsView view) {
  final shared = view.shared;
  final listed =
      view.sharedAccounts ??
      (shared != null
          ? [
              McpModelSharedAccount(
                accountId: shared.accountId,
                isDefault: true,
                status: shared.status,
                label: shared.label,
                signedInBy: shared.signedInBy,
                createdAt: shared.createdAt,
                canSignIn: shared.canSignIn,
                canRemove: shared.canRemove,
                agents: shared.agents,
                hiddenAgentCount: shared.hiddenAgentCount,
                canEditAgents: shared.canEditAgents,
                canMakeDefault: shared.canMakeDefault,
                removalLeavesWithoutAccount: shared.removalLeavesWithoutAccount,
              ),
            ]
          : const <McpModelSharedAccount>[]);
  final sorted = [...listed];
  sorted.sort((a, b) {
    if (a.isDefault != b.isDefault) return a.isDefault ? -1 : 1;
    return a.createdAt.compareTo(b.createdAt);
  });
  return sorted;
}

/// What "Connect account" can still connect from the server's `can.*` flags
/// (Web `mcpModelConnectKinds`).
({bool shared, bool addShared, bool personal}) mcpModelConnectKinds(
  McpModelAccountsView view,
) {
  final hasShared = mcpModelSharedAccounts(view).isNotEmpty;
  final addShared = hasShared && view.can.addShared;
  return (
    shared: hasShared ? addShared : view.can.connectShared,
    addShared: addShared,
    personal:
        view.can.connectPersonal &&
        view.authMode != McpAuthKind.headers &&
        !view.personal.any((account) => account.isMine),
  );
}

/// The viewer's own account first, then others by owner displayName ascending,
/// with former members (null displayName) last (Web `mcpModelPersonalOrder`).
List<McpModelPersonalAccount> mcpModelPersonalOrder(
  List<McpModelPersonalAccount> personal,
) {
  final sorted = [...personal];
  sorted.sort((a, b) {
    if (a.isMine != b.isMine) return a.isMine ? -1 : 1;
    final aNull = a.owner.displayName == null;
    final bNull = b.owner.displayName == null;
    if (aNull != bNull) return aNull ? 1 : -1;
    return (a.owner.displayName ?? '').toLowerCase().compareTo(
      (b.owner.displayName ?? '').toLowerCase(),
    );
  });
  return sorted;
}

/// Where [agentIds] go once an account is taken off them (Web
/// `mcpModelAfterRemoval`): a named shared account first, else the default
/// unless excluded, else nowhere; nowhere when the creator turned the App off.
({List<String> toShared, List<String> toNone}) mcpModelAfterRemoval(
  McpModelAccountsView view,
  List<String> agentIds, {
  String? leaving,
}) {
  final accounts = mcpModelSharedAccounts(view);
  final hasDefault = accounts.any(
    (account) => account.isDefault && account.accountId != leaving,
  );
  final named = {
    for (final account in accounts)
      if (!account.isDefault && account.accountId != leaving)
        for (final agent in account.agents) agent.agentId,
  };
  final excluded = view.excludedAgentIds.toSet();
  final creatorOff = {
    for (final exclusion in view.exclusions)
      if (exclusion.creatorOff) exclusion.agentId,
  };
  final toShared = <String>[];
  final toNone = <String>[];
  for (final agentId in agentIds) {
    if (!creatorOff.contains(agentId) &&
        (named.contains(agentId) ||
            (hasDefault && !excluded.contains(agentId)))) {
      toShared.add(agentId);
    } else {
      toNone.add(agentId);
    }
  }
  return (toShared: toShared, toNone: toNone);
}

/// Whether [uses] is a named (non-default) shared account with an accountId
/// (Web `mcpModelUsesNamedShared`).
bool mcpModelUsesNamedShared(McpModelAgentUses uses) =>
    uses is McpModelAgentUsesShared &&
    !uses.isDefault &&
    uses.accountId != null &&
    uses.accountId!.isNotEmpty;

/// How Agent › Apps describes which shared account an Agent uses (Web
/// `mcpModelSharedUsesText`).
enum McpModelSharedUsesKind { defaultAccount, namedLabeled, namedUnlabeled }

({McpModelSharedUsesKind kind, String? label}) mcpModelSharedUsesDisplay(
  McpModelAgentUsesShared uses,
) {
  if (!mcpModelUsesNamedShared(uses)) {
    return (kind: McpModelSharedUsesKind.defaultAccount, label: null);
  }
  final label = uses.label?.trim() ?? '';
  return label.isNotEmpty
      ? (kind: McpModelSharedUsesKind.namedLabeled, label: label)
      : (kind: McpModelSharedUsesKind.namedUnlabeled, label: null);
}

/// How a shared account is identified where it must be told apart from other
/// shared accounts (Web `mcpModelSharedAccountName`): its unique OAuth sign-in
/// label when no other shared account shares it, else its structural role.
sealed class McpModelSharedIdentity {
  const McpModelSharedIdentity();
}

final class McpModelSharedIdentityLabel extends McpModelSharedIdentity {
  const McpModelSharedIdentityLabel(this.label);
  final String label;
}

final class McpModelSharedIdentityDefault extends McpModelSharedIdentity {
  const McpModelSharedIdentityDefault();
}

final class McpModelSharedIdentityNamed extends McpModelSharedIdentity {
  const McpModelSharedIdentityNamed({
    required this.agentIds,
    required this.hiddenAgentCount,
  });

  final List<String> agentIds;
  final int hiddenAgentCount;
}

McpModelSharedIdentity mcpModelSharedAccountIdentity(
  McpModelSharedAccount account,
  List<McpModelSharedAccount> accounts,
  McpAuthKind authMode,
) {
  String? labelOf(McpModelSharedAccount item) {
    if (authMode != McpAuthKind.oauth) return null;
    final trimmed = item.label?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  final label = labelOf(account);
  if (label != null &&
      !accounts.any(
        (other) =>
            other.accountId != account.accountId && labelOf(other) == label,
      )) {
    return McpModelSharedIdentityLabel(label);
  }
  if (account.isDefault) return const McpModelSharedIdentityDefault();
  return McpModelSharedIdentityNamed(
    agentIds: [for (final agent in account.agents) agent.agentId],
    hiddenAgentCount: account.hiddenAgentCount < 0
        ? 0
        : account.hiddenAgentCount,
  );
}

/// What is being confirmed on a shared account (Web `McpModelSharedChangeKind`).
enum McpModelSharedChangeKind { makeDefault, removeNamed, removeDefault }

/// One structured impact line for a shared-account dry-run confirmation (Web
/// `mcpModelImpactLines`).
enum McpModelImpactLineKind {
  toThis,
  toDefault,
  toOther,
  lost,
  lostDropped,
  droppedNamed,
  noDefault,
  noDefaultNone,
}

class McpModelImpactLine {
  const McpModelImpactLine({
    required this.kind,
    this.count = 0,
    this.agentIds = const [],
  });

  final McpModelImpactLineKind kind;
  final int count;
  final List<String> agentIds;

  /// Count of affected agents the viewer cannot see.
  int get hiddenCount => count > agentIds.length ? count - agentIds.length : 0;

  /// Whether visible names exceed [mcpModelImpactNamesShown] and should fold.
  bool get foldsNames => agentIds.length > mcpModelImpactNamesShown;
}

/// Whether every Agent losing the App on make-default is one dropped because
/// the default excludes it (Web `mcpModelOnlyDroppedLost`).
bool mcpModelOnlyDroppedLost(
  McpSharedAccountImpact impact,
  McpExcludedNamedDropped dropped,
) {
  if (impact.lostAccess <= 0 || impact.lostAccess != dropped.count) {
    return false;
  }
  final droppedIds = dropped.agentIds.toSet();
  return impact.lostAccessAgentIds.length == dropped.agentIds.length &&
      impact.lostAccessAgentIds.every(droppedIds.contains);
}

/// Computes the ordered impact lines for confirming a shared-account change
/// (Web `mcpModelImpactLines`). Empty means nothing is affected.
List<McpModelImpactLine> mcpModelImpactPlan({
  required McpModelSharedChangeKind kind,
  required McpSharedAccountChange change,
  required bool hasDefault,
  required bool othersRemain,
  List<String> leavesWithoutAccount = const [],
}) {
  final impact = change.impact;
  final lines = <McpModelImpactLine>[];
  void addLost() {
    if (impact.lostAccess > 0) {
      lines.add(
        McpModelImpactLine(
          kind: McpModelImpactLineKind.lost,
          count: impact.lostAccess,
          agentIds: impact.lostAccessAgentIds,
        ),
      );
    }
  }

  if (kind == McpModelSharedChangeKind.makeDefault) {
    if (impact.changedAccount > 0) {
      lines.add(
        McpModelImpactLine(
          kind: McpModelImpactLineKind.toThis,
          count: impact.changedAccount,
          agentIds: impact.changedAccountAgentIds,
        ),
      );
    }
    final dropped = change.excludedNamedDropped;
    if (dropped != null &&
        dropped.count > 0 &&
        mcpModelOnlyDroppedLost(impact, dropped)) {
      lines.add(
        McpModelImpactLine(
          kind: McpModelImpactLineKind.lostDropped,
          count: impact.lostAccess,
          agentIds: impact.lostAccessAgentIds,
        ),
      );
      return lines;
    }
    addLost();
    if (dropped != null && dropped.count > 0) {
      lines.add(
        McpModelImpactLine(
          kind: McpModelImpactLineKind.droppedNamed,
          count: dropped.count,
          agentIds: dropped.agentIds,
        ),
      );
    }
    return lines;
  }

  if (kind == McpModelSharedChangeKind.removeDefault && othersRemain) {
    final ids = impact.lostAccessAgentIds.isNotEmpty
        ? impact.lostAccessAgentIds
        : leavesWithoutAccount;
    final count = impact.lostAccess > ids.length
        ? impact.lostAccess
        : ids.length;
    if (impact.changedAccount > 0) {
      lines.add(
        McpModelImpactLine(
          kind: McpModelImpactLineKind.toOther,
          count: impact.changedAccount,
          agentIds: impact.changedAccountAgentIds,
        ),
      );
    }
    lines.add(
      count > 0
          ? McpModelImpactLine(
              kind: McpModelImpactLineKind.noDefault,
              count: count,
              agentIds: ids,
            )
          : const McpModelImpactLine(
              kind: McpModelImpactLineKind.noDefaultNone,
            ),
    );
    return lines;
  }

  if (impact.changedAccount > 0) {
    final toDefault =
        kind == McpModelSharedChangeKind.removeNamed && hasDefault;
    lines.add(
      McpModelImpactLine(
        kind: toDefault
            ? McpModelImpactLineKind.toDefault
            : McpModelImpactLineKind.toOther,
        count: impact.changedAccount,
        agentIds: impact.changedAccountAgentIds,
      ),
    );
  }
  addLost();
  return lines;
}

/// Known `notGiven` reasons mapped to typed variants (Web `NOT_GIVEN_IDS`).
enum McpNotGivenKind {
  usesAnotherPersonalAccount,
  usesAnotherSharedAccount,
  appOffForAgent,
  excludedByAdmin,
  notFound,
  unavailable,
  other;

  static McpNotGivenKind parse(String reason) => switch (reason) {
    'uses_another_personal_account' => usesAnotherPersonalAccount,
    'uses_another_shared_account' => usesAnotherSharedAccount,
    'app_off_for_agent' => appOffForAgent,
    'excluded_by_admin' => excludedByAdmin,
    'not_found' => notFound,
    'unavailable' => unavailable,
    _ => other,
  };
}

/// The account row's "sign in again" control id (Web
/// `mcpModelSignInAgainTestId`): the default shared account's, a named one's,
/// or a personal one's.
String mcpModelSharedSignInAgainId(McpModelSharedAccount account) =>
    account.isDefault
    ? 'mcp-model-shared-sign-in'
    : 'mcp-model-shared-sign-in-${account.accountId}';

String mcpModelPersonalSignInAgainId(McpModelPersonalAccount account) =>
    'mcp-model-personal-sign-in-${account.accountId}';

/// One Agent as the agent store sends it, for [mcpModelAgentLookup] (Web
/// `McpModelStoreAgent`).
class McpModelStoreAgent {
  const McpModelStoreAgent({
    required this.id,
    this.name = '',
    this.displayName,
    this.avatarUrl,
    this.managedByAppInstallId,
  });

  final String id;
  final String name;
  final String? displayName;
  final String? avatarUrl;
  final String? managedByAppInstallId;
}

/// What the agent store says about an Agent, for its name and face (Web
/// `McpModelAgentInfo`).
class McpModelAgentInfo {
  const McpModelAgentInfo({
    required this.agentId,
    required this.name,
    required this.avatarUrl,
    required this.appBot,
  });

  final String agentId;
  final String name;
  final String? avatarUrl;

  /// An App's own bot: no use for an account, so never offered in a picker.
  final bool appBot;
}

/// Looks Agents up by id in the agent store (display name, else name); one it
/// doesn't have reads as its id's start (Web `mcpModelAgentLookup`).
McpModelAgentInfo Function(String) mcpModelAgentLookup(
  Iterable<McpModelStoreAgent> storeAgents,
) {
  final byId = {for (final agent in storeAgents) agent.id: agent};
  return (agentId) {
    final agent = byId[agentId];
    final display = agent?.displayName ?? '';
    final name = agent?.name ?? '';
    return McpModelAgentInfo(
      agentId: agentId,
      name: display.isNotEmpty
          ? display
          : name.isNotEmpty
          ? name
          : agentId.length <= 8
          ? agentId
          : agentId.substring(0, 8),
      avatarUrl: agent?.avatarUrl,
      appBot: (agent?.managedByAppInstallId ?? '').isNotEmpty,
    );
  };
}

/// A person's name as the answer sends it; null when they have no live name
/// (left the server), so the surface shows its former-member copy (Web
/// `mcpModelPersonName`).
String? mcpModelPersonName(String? displayName) {
  final name = displayName?.trim() ?? '';
  return name.isEmpty ? null : name;
}

/// Who the default shared account (and a no-sign-in App) reaches (Web
/// `mcpModelReachText`): every Agent, or every Agent except the excluded.
sealed class McpModelReach {
  const McpModelReach();
}

final class McpModelReachAll extends McpModelReach {
  const McpModelReachAll();
}

final class McpModelReachAllExcept extends McpModelReach {
  const McpModelReachAllExcept(this.agentIds);

  final List<String> agentIds;
}

McpModelReach mcpModelReach(List<String> excludedAgentIds) {
  final ids = [...excludedAgentIds];
  return ids.isEmpty ? const McpModelReachAll() : McpModelReachAllExcept(ids);
}

/// What a shared account row's description says (Web
/// `mcpModelSharedRowDescription`).
enum McpModelSharedRowLineKind {
  reachAll,
  reachAllExcept,
  namedHiddenOnly,
  namedNone,
  namedOnly,
  namedOnlyHidden,
}

class McpModelSharedRowLine {
  const McpModelSharedRowLine({
    required this.kind,
    this.agentIds = const [],
    this.count = 0,
  });

  final McpModelSharedRowLineKind kind;

  /// The visible Agents named on a named account, or the excluded ones for
  /// the default (in the order given).
  final List<String> agentIds;

  /// Hidden Agents the viewer can't see (named accounts) or excluded ones.
  final int count;
}

/// The default reaches everyone but the excluded; a named account says who it
/// is named for, counting the ones the viewer can't see (Web
/// `mcpModelSharedRowDescription`).
McpModelSharedRowLine mcpModelSharedRowDescription(
  McpModelSharedAccount account,
  List<String> excludedAgentIds,
) {
  if (account.isDefault) {
    final excluded = [...excludedAgentIds];
    return excluded.isEmpty
        ? const McpModelSharedRowLine(kind: McpModelSharedRowLineKind.reachAll)
        : McpModelSharedRowLine(
            kind: McpModelSharedRowLineKind.reachAllExcept,
            agentIds: excluded,
          );
  }
  final hidden = account.hiddenAgentCount < 0 ? 0 : account.hiddenAgentCount;
  if (account.agents.isEmpty) {
    return hidden > 0
        ? McpModelSharedRowLine(
            kind: McpModelSharedRowLineKind.namedHiddenOnly,
            count: hidden,
          )
        : const McpModelSharedRowLine(
            kind: McpModelSharedRowLineKind.namedNone,
          );
  }
  final ids = [for (final agent in account.agents) agent.agentId];
  return hidden > 0
      ? McpModelSharedRowLine(
          kind: McpModelSharedRowLineKind.namedOnlyHidden,
          agentIds: ids,
          count: hidden,
        )
      : McpModelSharedRowLine(
          kind: McpModelSharedRowLineKind.namedOnly,
          agentIds: ids,
        );
}

/// The Agents an impact names (Web `mcpModelImpactNames`): null when the
/// viewer can see none of them; past [mcpModelImpactNamesShown] the first two
/// stand for the list; [hiddenCount] counts the Agents the viewer can't see.
sealed class McpModelImpactNames {
  const McpModelImpactNames();
}

final class McpModelImpactNamesListed extends McpModelImpactNames {
  const McpModelImpactNamesListed(this.agentIds, {this.hiddenCount = 0});

  final List<String> agentIds;
  final int hiddenCount;
}

final class McpModelImpactNamesFolded extends McpModelImpactNames {
  const McpModelImpactNamesFolded({
    required this.first,
    required this.second,
    required this.count,
    required this.rest,
    this.hiddenCount = 0,
  });

  final String first;
  final String second;

  /// The whole visible list's length (Web's `{count}` in namesFolded).
  final int count;

  /// How many visible names follow the first two.
  final int rest;
  final int hiddenCount;
}

McpModelImpactNames? mcpModelImpactNames(List<String> ids, int total) {
  if (ids.isEmpty) return null;
  final hidden = total - ids.length;
  final hiddenCount = hidden > 0 ? hidden : 0;
  if (ids.length > mcpModelImpactNamesShown) {
    return McpModelImpactNamesFolded(
      first: ids[0],
      second: ids[1],
      count: ids.length,
      rest: ids.length - 2,
      hiddenCount: hiddenCount,
    );
  }
  return McpModelImpactNamesListed(ids, hiddenCount: hiddenCount);
}

/// One line of what a give did (Web `mcpGiveOutcomeLines`).
sealed class McpGiveOutcomeLine {
  const McpGiveOutcomeLine();
}

final class McpGiveOutcomeGiven extends McpGiveOutcomeLine {
  const McpGiveOutcomeGiven(this.agentIds);

  final List<String> agentIds;
}

final class McpGiveOutcomeNotGiven extends McpGiveOutcomeLine {
  const McpGiveOutcomeNotGiven({
    required this.agentId,
    required this.reason,
    required this.kind,
  });

  final String agentId;

  /// The server's reason as sent (a value this build doesn't know stays).
  final String reason;

  /// [reason] as a known kind, else [McpNotGivenKind.other].
  final McpNotGivenKind kind;
}

/// A give's outcome as lines, from the server's answer alone; [warning] when
/// some Agent wasn't given it (Web `mcpGiveOutcomeLines`).
({List<McpGiveOutcomeLine> lines, bool warning}) mcpGiveOutcomeLines(
  McpGiveOutcome outcome,
) {
  final lines = <McpGiveOutcomeLine>[];
  if (outcome.given.isNotEmpty) {
    lines.add(McpGiveOutcomeGiven(outcome.given));
  }
  for (final item in outcome.notGiven) {
    lines.add(
      McpGiveOutcomeNotGiven(
        agentId: item.agentId,
        reason: item.reason,
        kind: McpNotGivenKind.parse(item.reason),
      ),
    );
  }
  return (lines: lines, warning: outcome.notGiven.isNotEmpty);
}

/// One line of what a shared-account change did (Web
/// `mcpModelSharedChangeDoneLines`).
sealed class McpModelSharedChangeDoneLine {
  const McpModelSharedChangeDoneLine();
}

final class McpModelSharedChangeDoneHeadline
    extends McpModelSharedChangeDoneLine {
  const McpModelSharedChangeDoneHeadline({required this.madeDefault});

  /// True: became the default; false: a shared account was removed.
  final bool madeDefault;
}

final class McpModelSharedChangeDoneMoved extends McpModelSharedChangeDoneLine {
  const McpModelSharedChangeDoneMoved(this.count);

  final int count;
}

final class McpModelSharedChangeDoneLost extends McpModelSharedChangeDoneLine {
  const McpModelSharedChangeDoneLost(this.count);

  final int count;
}

List<McpModelSharedChangeDoneLine> mcpModelSharedChangeDoneLines(
  McpModelSharedChangeKind kind,
  McpSharedAccountChange change,
) => [
  McpModelSharedChangeDoneHeadline(
    madeDefault: kind == McpModelSharedChangeKind.makeDefault,
  ),
  if (change.impact.changedAccount > 0)
    McpModelSharedChangeDoneMoved(change.impact.changedAccount),
  if (change.impact.lostAccess > 0)
    McpModelSharedChangeDoneLost(change.impact.lostAccess),
];
