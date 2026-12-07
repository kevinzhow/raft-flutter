// What removing an App from this Server does, line by line (Web 1.45
// features/apps/appRemoveLines.ts): the bullets of "Remove {app} from
// {server}?" (AppRemoveDialog). Pure: the caller hands in what it read from
// the App's live entry, this says which lines the confirmation shows and
// with what. The sentences live where they are shown.
import 'app_card_buttons.dart'
    show
        CardButtonsOfficial,
        CardButtonsRead,
        CardButtonsState,
        CardButtonsView;

/// One bullet of Remove an App? (Web `AppRemoveLine`), by the sentence it
/// shows.
enum AppRemoveLineKind {
  /// "Every agent loses it at once."
  agents('agents'),

  /// The same, "and its cards in chat stop responding."
  agentsAndCards('agents'),

  /// "@{handle} is archived, and the tasks it claimed are released."
  bot('bot'),

  /// "The text it adds to every agent's system prompt is removed."
  promptText('prompt'),

  /// "Sign-ins to it with Raft on this server end."
  signIns('login'),

  /// "Which agents can use it won't be kept."
  accessNotKept('access'),

  /// "Raft won't add it back on its own…"
  officialOptOut('official'),

  /// "What it keeps itself stays with its developer (see {section})."
  keeps('keeps'),

  /// An MCP App's team and members' own accounts.
  mcpAccounts('accounts'),
  mcpSharedAccounts('accounts'),
  mcpPersonalAccounts('accounts'),

  /// "Nothing in {app} is deleted."
  mcpContentKept('content');

  const AppRemoveLineKind(this.key);

  /// Web's `line.key` (`data-line`): the list key, shared by the variants of
  /// one line.
  final String key;
}

/// One bullet: which sentence, and the one value it names ([AppRemoveLineKind
/// .bot] the account's handle, [AppRemoveLineKind.mcpContentKept] the App's
/// name); null for the sentences that name none.
class AppRemoveLine {
  const AppRemoveLine(this.kind, [this.value]);
  final AppRemoveLineKind kind;
  final String? value;

  @override
  bool operator ==(Object other) =>
      other is AppRemoveLine && other.kind == kind && other.value == value;

  @override
  int get hashCode => Object.hash(kind, value);

  @override
  String toString() => 'AppRemoveLine(${kind.name}, $value)';
}

/// What Remove needs to know about the App it was asked for.
sealed class AppRemoveFacts {
  const AppRemoveFacts();
}

/// A Raft App installed here, as the server's uninstall does it
/// (`DELETE /integrations/marketplace/:id/install`).
class RaftAppRemoveFacts extends AppRemoveFacts {
  const RaftAppRemoveFacts({
    required this.cardsRespond,
    required this.botHandle,
    required this.promptText,
    required this.agentAccessNarrowed,
    required this.official,
  });

  /// Its card buttons answer a press here now ([cardButtonsRespond]): only
  /// then does removing it make its cards in chat stop responding.
  final bool cardsRespond;

  /// Its account's handle while it is added here (`bot.grant == 'granted'`);
  /// null otherwise.
  final String? botHandle;

  /// It adds a When to use text to every agent's system prompt.
  final bool promptText;

  /// Which agents can use it was narrowed (`agentAccess.allAgents` false).
  final bool agentAccessNarrowed;

  /// Raft lists it and adds it back on its own.
  final bool official;
}

/// An MCP App added from Raft's list (`DELETE /mcp/apps/:id`).
class McpAppRemoveFacts extends AppRemoveFacts {
  const McpAppRemoveFacts({
    required this.name,
    required this.sharedAccounts,
    required this.personalAccounts,
  });
  final String name;

  /// The team's accounts, and the ones members connected themselves.
  final int sharedAccounts, personalAccounts;
}

/// The bullets [facts] asks for, in Web's order.
///
/// A Raft App (Web `appRemoveLines`): every agent loses it, and its cards
/// stop responding while its card buttons answer here now; its account in
/// Raft is archived and the tasks it claimed released, while it is added; its
/// When to use leaves every agent's system prompt; Login with Raft sign-ins
/// to it on this Server end; which agents can use it isn't kept, when it was
/// narrowed; an official App isn't added back on its own; and what it keeps
/// itself stays with its developer.
///
/// An MCP App (Web `mcpAppRemoveLines`): every agent loses its tools, its
/// accounts are deleted with it (said only where it has some), and nothing in
/// the service itself is touched.
List<AppRemoveLine> appRemoveLines(AppRemoveFacts facts) => switch (facts) {
  RaftAppRemoveFacts(
    :final cardsRespond,
    :final botHandle,
    :final promptText,
    :final agentAccessNarrowed,
    :final official,
  ) =>
    [
      AppRemoveLine(
        cardsRespond
            ? AppRemoveLineKind.agentsAndCards
            : AppRemoveLineKind.agents,
      ),
      if (botHandle != null) AppRemoveLine(AppRemoveLineKind.bot, botHandle),
      if (promptText) const AppRemoveLine(AppRemoveLineKind.promptText),
      const AppRemoveLine(AppRemoveLineKind.signIns),
      if (agentAccessNarrowed)
        const AppRemoveLine(AppRemoveLineKind.accessNotKept),
      if (official) const AppRemoveLine(AppRemoveLineKind.officialOptOut),
      const AppRemoveLine(AppRemoveLineKind.keeps),
    ],
  McpAppRemoveFacts(
    :final name,
    :final sharedAccounts,
    :final personalAccounts,
  ) =>
    [
      const AppRemoveLine(AppRemoveLineKind.agents),
      if (sharedAccounts > 0 && personalAccounts > 0)
        const AppRemoveLine(AppRemoveLineKind.mcpAccounts)
      else if (sharedAccounts > 0)
        const AppRemoveLine(AppRemoveLineKind.mcpSharedAccounts)
      else if (personalAccounts > 0)
        const AppRemoveLine(AppRemoveLineKind.mcpPersonalAccounts),
      AppRemoveLine(AppRemoveLineKind.mcpContentKept, name),
    ],
};

/// Whether the App's card buttons answer a press here now (Web
/// `cardButtonsRespond`): an official App's, or ones this Server allowed or
/// switched on. No read, buttons not allowed, off, paused or waiting on
/// Approve update already don't respond, so removing it stops nothing. This
/// is narrower than [CardButtonsView.on], which the row's switch reads.
bool cardButtonsRespond(CardButtonsRead? read) => switch (read) {
  null => false,
  CardButtonsOfficial() => true,
  CardButtonsView(:final state) =>
    state == CardButtonsState.allowed || state == CardButtonsState.on,
};

/// What an installed App's record (`GET /integrations/marketplace`, or its
/// clients row) says about it, as Remove reads it.
RaftAppRemoveFacts raftAppRemoveFacts(
  Map<String, dynamic> record, {
  required bool cardsRespond,
}) {
  final bot = record['bot'], handle = bot is Map ? bot['handle'] : null;
  final whenToUse = record['whenToUse'];
  return RaftAppRemoveFacts(
    cardsRespond: cardsRespond,
    // Added here: its account posts and claims tasks. A blank handle names
    // nothing, so it says nothing.
    botHandle: bot is Map && bot['grant'] == 'granted' && handle is String
        ? (handle.isEmpty ? null : handle)
        : null,
    promptText: whenToUse is String && whenToUse.trim().isNotEmpty,
    agentAccessNarrowed: _agentAccessNarrowed(record['agentAccess']),
    official: record['official'] == true,
  );
}

/// Web `agentAccess && !agentAccess.allAgents`. A server that sends no
/// `allAgents` gets the rule it computes it with (oauthService
/// `uninstallOAuthClientInstallInTransaction`'s read): the range is Selected
/// agents, or an agent is excepted.
bool _agentAccessNarrowed(Object? raw) {
  if (raw is! Map) return false;
  if (raw['allAgents'] case final bool allAgents) return !allAgents;
  final except = raw['exceptAgentIds'];
  return raw['mode'] == 'selected' || (except is List && except.isNotEmpty);
}
