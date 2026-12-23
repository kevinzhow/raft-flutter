// What the account-model surfaces say, built from the structured view helpers
// in data/mcp_account_model_view.dart (Web v1.71.2 mcpAccountModelView.ts
// text functions). The catalog keys are the Web en.ts strings, ICU plurals
// included (see features/icu_message.dart).

import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/managed_mcp_apps.dart' show McpAuthKind;
import '../data/mcp_account_model.dart';
import '../data/mcp_account_model_view.dart';
import '../data/source_list_format.dart';
import 'icu_message.dart';

bool _zh(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'zh';

String _names(
  BuildContext context,
  Iterable<String> ids,
  String Function(String) nameOf,
) => joinConjunction([for (final id in ids) nameOf(id)], chinese: _zh(context));

/// A person's name as the answer sends it; a former member's placeholder
/// (Web `mcpModelPersonName`).
String mcpModelPersonWords(BuildContext context, String? displayName) =>
    mcpModelPersonName(displayName) ?? raftText(context, 'Former member');

/// 「全部 Agent」 or 「全部 Agent，除了 …」 (Web `mcpModelReachText`).
String mcpModelReachWords(
  BuildContext context,
  List<String> excludedAgentIds,
  String Function(String) nameOf,
) => switch (mcpModelReach(excludedAgentIds)) {
  McpModelReachAll() => raftText(context, 'All agents'),
  McpModelReachAllExcept(:final agentIds) => raftFormat(
    context,
    'All agents except {names}',
    {'names': _names(context, agentIds, nameOf)},
  ),
};

/// A shared account row's description (Web `mcpModelSharedRowDescription`).
String mcpModelSharedRowWords(
  BuildContext context,
  McpModelSharedAccount account,
  List<String> excludedAgentIds,
  String Function(String) nameOf,
) {
  final line = mcpModelSharedRowDescription(account, excludedAgentIds);
  return switch (line.kind) {
    McpModelSharedRowLineKind.reachAll => raftText(context, 'All agents'),
    McpModelSharedRowLineKind.reachAllExcept => raftFormat(
      context,
      'All agents except {names}',
      {'names': _names(context, line.agentIds, nameOf)},
    ),
    McpModelSharedRowLineKind.namedHiddenOnly => icuText(
      context,
      '{count, plural, one {Only for # agent you can\'t see} other {Only for # agents you can\'t see}}',
      {'count': line.count},
    ),
    McpModelSharedRowLineKind.namedNone => raftText(
      context,
      'Not given to any agent yet',
    ),
    McpModelSharedRowLineKind.namedOnly => raftFormat(
      context,
      'Only for {names}',
      {'names': _names(context, line.agentIds, nameOf)},
    ),
    McpModelSharedRowLineKind.namedOnlyHidden => raftFormat(
      context,
      'Only for {names}, and {count} more you can\'t see',
      {'names': _names(context, line.agentIds, nameOf), 'count': line.count},
    ),
  };
}

/// What a shared account is called where it must be told apart from the App's
/// others (Web `mcpModelSharedAccountName`): its own sign-in label, else its
/// structural description.
String mcpModelSharedAccountNameWords(
  BuildContext context,
  McpModelSharedAccount account,
  List<McpModelSharedAccount> accounts,
  McpAuthKind authMode,
  String Function(String) nameOf,
) {
  final identity = mcpModelSharedAccountIdentity(account, accounts, authMode);
  switch (identity) {
    case McpModelSharedIdentityLabel(:final label):
      return label;
    case McpModelSharedIdentityDefault():
      return raftText(context, 'Default shared account');
    case McpModelSharedIdentityNamed(:final agentIds, :final hiddenAgentCount):
      if (agentIds.isEmpty) {
        return hiddenAgentCount > 0
            ? icuText(
                context,
                '{count, plural, one {Shared account (only for # agent you can\'t see)} other {Shared account (only for # agents you can\'t see)}}',
                {'count': hiddenAgentCount},
              )
            : raftText(context, 'Shared account (not given to any agent yet)');
      }
      final names = _names(context, agentIds, nameOf);
      return hiddenAgentCount > 0
          ? raftFormat(
              context,
              'Shared account (only for {names}, and {count} more you can\'t see)',
              {'names': names, 'count': hiddenAgentCount},
            )
          : raftFormat(context, 'Shared account (only for {names})', {
              'names': names,
            });
  }
}

/// The impact names as words (Web `mcpModelImpactNames`); null when the
/// viewer can see none of them.
String? mcpModelImpactNamesWords(
  BuildContext context,
  McpModelImpactNames? names,
  String Function(String) nameOf,
) {
  if (names == null) return null;
  String? withHidden(String listed, int hidden) => hidden > 0
      ? raftFormat(context, '{names}, and {count} more you can\'t see', {
          'names': listed,
          'count': hidden,
        })
      : listed;
  switch (names) {
    case McpModelImpactNamesListed(:final agentIds, :final hiddenCount):
      return withHidden(_names(context, agentIds, nameOf), hiddenCount);
    case McpModelImpactNamesFolded(
      :final first,
      :final second,
      :final count,
      :final rest,
      :final hiddenCount,
    ):
      final folded = raftFormat(context, '{first}, {second} and {rest} more', {
        'first': nameOf(first),
        'second': nameOf(second),
        'count': count,
        'rest': rest,
      });
      return withHidden(folded, hiddenCount);
  }
}

String _impactSentence(
  BuildContext context,
  String withList,
  String countOnly,
  List<String> ids,
  int count,
  String app,
  String Function(String) nameOf,
) {
  final names = mcpModelImpactNamesWords(
    context,
    mcpModelImpactNames(ids, count),
    nameOf,
  );
  return names == null
      ? icuText(context, countOnly, {'count': count, 'app': app})
      : icuText(context, withList, {
          'count': count,
          'app': app,
          'names': names,
        });
}

/// A shared-account change's impact in sentences, from its dry run (Web
/// `mcpModelImpactLines`).
List<String> mcpModelImpactPlanWords(
  BuildContext context, {
  required McpModelSharedChangeKind kind,
  required McpSharedAccountChange change,
  required String appName,
  required bool hasDefault,
  required bool othersRemain,
  List<String> leavesWithoutAccount = const [],
  required String Function(String) nameOf,
}) {
  final lines = <String>[];
  for (final line in mcpModelImpactPlan(
    kind: kind,
    change: change,
    hasDefault: hasDefault,
    othersRemain: othersRemain,
    leavesWithoutAccount: leavesWithoutAccount,
  )) {
    switch (line.kind) {
      case McpModelImpactLineKind.toThis:
        lines.add(
          _impactSentence(
            context,
            '{count, plural, one {# agent will switch to this account: {names}.} other {# agents will switch to this account: {names}.}}',
            '{count, plural, one {# agent will switch to this account.} other {# agents will switch to this account.}}',
            line.agentIds,
            line.count,
            appName,
            nameOf,
          ),
        );
      case McpModelImpactLineKind.toDefault:
        lines.add(
          _impactSentence(
            context,
            '{count, plural, one {# agent will switch to the default account: {names}.} other {# agents will switch to the default account: {names}.}}',
            '{count, plural, one {# agent will switch to the default account.} other {# agents will switch to the default account.}}',
            line.agentIds,
            line.count,
            appName,
            nameOf,
          ),
        );
      case McpModelImpactLineKind.toOther:
        lines.add(
          _impactSentence(
            context,
            '{count, plural, one {# agent will switch to another account: {names}.} other {# agents will switch to another account: {names}.}}',
            '{count, plural, one {# agent will switch to another account.} other {# agents will switch to another account.}}',
            line.agentIds,
            line.count,
            appName,
            nameOf,
          ),
        );
      case McpModelImpactLineKind.lost:
        lines.add(
          _impactSentence(
            context,
            '{count, plural, one {# agent won\'t be able to use {app}: {names}.} other {# agents won\'t be able to use {app}: {names}.}}',
            '{count, plural, one {# agent won\'t be able to use {app}.} other {# agents won\'t be able to use {app}.}}',
            line.agentIds,
            line.count,
            appName,
            nameOf,
          ),
        );
      case McpModelImpactLineKind.lostDropped:
        lines.add(
          _impactSentence(
            context,
            '{count, plural, one {{names} won\'t be able to use {app}: it\'s excluded from the default account and was named on this account before.} other {{names} won\'t be able to use {app}: they\'re excluded from the default account and were named on this account before.}}',
            '{count, plural, one {# agent won\'t be able to use {app}: it\'s excluded from the default account and was named on this account before.} other {# agents won\'t be able to use {app}: they\'re excluded from the default account and were named on this account before.}}',
            line.agentIds,
            line.count,
            appName,
            nameOf,
          ),
        );
      case McpModelImpactLineKind.droppedNamed:
        lines.add(
          _impactSentence(
            context,
            '{count, plural, one {Of those, {names} is excluded from the default account; it was named on this account before.} other {Of those, {names} are excluded from the default account; they were named on this account before.}}',
            '{count, plural, one {Of those, # is excluded from the default account; it was named on this account before.} other {Of those, # are excluded from the default account; they were named on this account before.}}',
            line.agentIds,
            line.count,
            appName,
            nameOf,
          ),
        );
      case McpModelImpactLineKind.noDefault:
        lines.add(
          _impactSentence(
            context,
            '{count, plural, one {Once it\'s removed, {app} has no default account, and # agent can\'t use it until an admin makes another shared account the default: {names}.} other {Once it\'s removed, {app} has no default account, and # agents can\'t use it until an admin makes another shared account the default: {names}.}}',
            '{count, plural, one {Once it\'s removed, {app} has no default account, and # agent can\'t use it until an admin makes another shared account the default.} other {Once it\'s removed, {app} has no default account, and # agents can\'t use it until an admin makes another shared account the default.}}',
            line.agentIds,
            line.count,
            appName,
            nameOf,
          ),
        );
      case McpModelImpactLineKind.noDefaultNone:
        lines.add(
          raftFormat(
            context,
            'Once it\'s removed, {app} has no default account until an admin makes another shared account the default.',
            {'app': appName},
          ),
        );
    }
  }
  return lines;
}

/// What a shared-account change did, for the notice once it is written (Web
/// `mcpModelSharedChangeDoneLines`).
List<String> mcpModelSharedChangeDoneWords(
  BuildContext context,
  McpModelSharedChangeKind kind,
  McpSharedAccountChange change,
  String appName,
) => [
  for (final line in mcpModelSharedChangeDoneLines(kind, change))
    switch (line) {
      McpModelSharedChangeDoneHeadline(:final madeDefault) => raftText(
        context,
        madeDefault
            ? 'It\'s the default shared account now.'
            : 'Shared account removed.',
      ),
      McpModelSharedChangeDoneMoved(:final count) => icuText(
        context,
        '{count, plural, one {# agent switched to another account.} other {# agents switched to another account.}}',
        {'count': count},
      ),
      McpModelSharedChangeDoneLost(:final count) => icuText(
        context,
        '{count, plural, one {# agent can\'t use {app} now.} other {# agents can\'t use {app} now.}}',
        {'count': count, 'app': appName},
      ),
    },
];

/// A give's outcome as lines, from the server's answer alone (Web
/// `mcpGiveOutcomeLines`).
List<String> mcpGiveOutcomeWords(
  BuildContext context,
  McpGiveOutcome outcome,
  String Function(String) nameOf,
) => [
  for (final line in mcpGiveOutcomeLines(outcome).lines)
    switch (line) {
      McpGiveOutcomeGiven(:final agentIds) => raftFormat(
        context,
        'Given to {names}.',
        {'names': _names(context, agentIds, nameOf)},
      ),
      McpGiveOutcomeNotGiven(:final agentId, :final kind) => raftFormat(
        context,
        switch (kind) {
          McpNotGivenKind.usesAnotherPersonalAccount => '{agent} already uses another member’s own account. To give it yours, that member, an admin or {agent}’s creator takes it back first.',
          McpNotGivenKind.usesAnotherSharedAccount =>
            '{agent} already uses another shared account.',
          McpNotGivenKind.appOffForAgent =>
            '{agent} doesn’t have this App turned on.',
          McpNotGivenKind.excludedByAdmin =>
            'An admin excluded {agent} from this App.',
          McpNotGivenKind.notFound => '{agent} wasn\'t found.',
          McpNotGivenKind.unavailable =>
            'Your account can\'t be given to {agent} right now.',
          McpNotGivenKind.other => 'Your account wasn’t given to {agent}.',
        },
        {'agent': nameOf(agentId)},
      ),
    },
];

/// Where Agents go once an account is off them, as the confirmations say
/// (Web `mcpModelAfterRemoval` lines).
List<String> mcpModelAfterRemovalWords(
  BuildContext context,
  McpModelAccountsView view,
  List<String> agentIds,
  String appName,
  String Function(String) nameOf, {
  String? leaving,
}) {
  final after = mcpModelAfterRemoval(view, agentIds, leaving: leaving);
  return [
    if (after.toShared.isNotEmpty)
      raftFormat(context, '{names} will use the shared account.', {
        'names': _names(context, after.toShared, nameOf),
      }),
    if (after.toNone.isNotEmpty)
      raftFormat(context, '{names} won\'t be able to use {app}.', {
        'names': _names(context, after.toNone, nameOf),
        'app': appName,
      }),
  ];
}
