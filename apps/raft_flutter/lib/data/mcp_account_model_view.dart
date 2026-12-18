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
