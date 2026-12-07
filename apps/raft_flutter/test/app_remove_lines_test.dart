// Web 1.45 features/apps/appRemoveLines.ts: what removing an App from this
// Server does, line by line. Each line appears exactly when its fact holds,
// for a Raft App and for an MCP App added from Raft's list.
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/app_card_buttons.dart';
import 'package:raft_flutter/features/app_remove_lines.dart';

List<AppRemoveLineKind> _kinds(AppRemoveFacts facts) => [
  for (final line in appRemoveLines(facts)) line.kind,
];

/// A Raft App's facts; with nothing passed, one with no account here, no
/// agent text, open to every agent, not official, its cards not answering.
RaftAppRemoveFacts _facts({
  bool cardsRespond = false,
  String? botHandle,
  bool promptText = false,
  bool agentAccessNarrowed = false,
  bool official = false,
}) => RaftAppRemoveFacts(
  cardsRespond: cardsRespond,
  botHandle: botHandle,
  promptText: promptText,
  agentAccessNarrowed: agentAccessNarrowed,
  official: official,
);

/// An installed App's record (`GET /integrations/marketplace`) as Remove
/// reads it.
Map<String, dynamic> _record({
  Object? bot,
  Object? whenToUse,
  Object? agentAccess,
  bool official = false,
}) => {
  'id': 'github',
  'name': 'GitHub Issues',
  'privateShared': false,
  'installedAt': '2026-11-01T00:00:00Z',
  'bot': ?bot,
  'whenToUse': ?whenToUse,
  'agentAccess': ?agentAccess,
  'official': official,
};

void main() {
  group('a Raft App', () {
    test('always loses every agent, its sign-ins and what it keeps', () {
      expect(_kinds(_facts()), [
        AppRemoveLineKind.agents,
        AppRemoveLineKind.signIns,
        AppRemoveLineKind.keeps,
      ]);
    });

    test('says its cards stop responding only while they answer here now', () {
      expect(
        _kinds(_facts(cardsRespond: true)).first,
        AppRemoveLineKind.agentsAndCards,
      );
      expect(_kinds(_facts()).first, AppRemoveLineKind.agents);
      // One line either way: the cards variant replaces it, never adds one.
      expect(_kinds(_facts(cardsRespond: true)).length, 3);
    });

    test('names its account only while it is added here', () {
      final lines = appRemoveLines(_facts(botHandle: 'helper'));
      expect(_kinds(_facts(botHandle: 'helper')), [
        AppRemoveLineKind.agents,
        AppRemoveLineKind.bot,
        AppRemoveLineKind.signIns,
        AppRemoveLineKind.keeps,
      ]);
      expect(lines[1].value, 'helper');
      expect(_kinds(_facts()), isNot(contains(AppRemoveLineKind.bot)));
    });

    test('names its agent text only when it has one', () {
      expect(
        _kinds(_facts(promptText: true)),
        contains(AppRemoveLineKind.promptText),
      );
      expect(_kinds(_facts()), isNot(contains(AppRemoveLineKind.promptText)));
    });

    test('says which agents can use it is not kept only when it was '
        'narrowed', () {
      expect(
        _kinds(_facts(agentAccessNarrowed: true)),
        contains(AppRemoveLineKind.accessNotKept),
      );
      expect(
        _kinds(_facts()),
        isNot(contains(AppRemoveLineKind.accessNotKept)),
      );
    });

    test('says Raft will not add it back only for an official App', () {
      expect(
        _kinds(_facts(official: true)),
        contains(AppRemoveLineKind.officialOptOut),
      );
      expect(
        _kinds(_facts()),
        isNot(contains(AppRemoveLineKind.officialOptOut)),
      );
    });

    test('every line at once keeps Web\'s order', () {
      expect(
        _kinds(
          _facts(
            cardsRespond: true,
            botHandle: 'helper',
            promptText: true,
            agentAccessNarrowed: true,
            official: true,
          ),
        ),
        [
          AppRemoveLineKind.agentsAndCards,
          AppRemoveLineKind.bot,
          AppRemoveLineKind.promptText,
          AppRemoveLineKind.signIns,
          AppRemoveLineKind.accessNotKept,
          AppRemoveLineKind.officialOptOut,
          AppRemoveLineKind.keeps,
        ],
      );
    });

    test('one line of the same thing keeps one list key', () {
      expect(AppRemoveLineKind.agentsAndCards.key, 'agents');
      expect(AppRemoveLineKind.agents.key, 'agents');
    });
  });

  group('its record', () {
    test('names its account only while the account is granted', () {
      String? handle(String grant) => appRemoveLines(
        raftAppRemoveFacts(
          _record(bot: {'handle': 'helper', 'grant': grant, 'offered': true}),
          cardsRespond: false,
        ),
      ).where((line) => line.kind == AppRemoveLineKind.bot).firstOrNull?.value;
      expect(handle('granted'), 'helper');
      expect(handle('offered'), isNull);
      expect(handle('revoked'), isNull);
      expect(
        appRemoveLines(raftAppRemoveFacts(_record(), cardsRespond: false)),
        isNot(contains(const AppRemoveLine(AppRemoveLineKind.bot, 'helper'))),
      );
    });

    test('an agent text of only spaces is no agent text', () {
      bool prompt(Object? text) => appRemoveLines(
        raftAppRemoveFacts(_record(whenToUse: text), cardsRespond: false),
      ).any((line) => line.kind == AppRemoveLineKind.promptText);
      expect(prompt('Use it for issues'), isTrue);
      expect(prompt('   '), isFalse);
      expect(prompt(''), isFalse);
      expect(prompt(null), isFalse);
    });

    test('which agents can use it is narrowed as the server says', () {
      bool narrowed(Object? access) => appRemoveLines(
        raftAppRemoveFacts(_record(agentAccess: access), cardsRespond: false),
      ).any((line) => line.kind == AppRemoveLineKind.accessNotKept);
      expect(narrowed({'allAgents': false, 'mode': 'selected'}), isTrue);
      expect(narrowed({'allAgents': true, 'mode': 'all'}), isFalse);
      // No installation range at all: nothing was narrowed.
      expect(narrowed(null), isFalse);
      // A server that sends no `allAgents`: Selected agents, or an excepted
      // agent, is the same narrowing (server oauthService.ts).
      expect(narrowed({'mode': 'selected'}), isTrue);
      expect(
        narrowed({
          'mode': 'all',
          'exceptAgentIds': <String>['a'],
        }),
        isTrue,
      );
      expect(narrowed({'mode': 'all', 'exceptAgentIds': <String>[]}), isFalse);
      expect(narrowed({'agentIds': <String>[]}), isFalse);
    });

    test('an official App opts out', () {
      expect(
        appRemoveLines(
          raftAppRemoveFacts(_record(official: true), cardsRespond: false),
        ).map((line) => line.kind),
        contains(AppRemoveLineKind.officialOptOut),
      );
    });
  });

  group('its card buttons', () {
    CardButtonsView view(CardButtonsState state) =>
        CardButtonsView(mode: CardButtonsMode.allow, state: state);
    test('answer here now only where Web says they do', () {
      expect(cardButtonsRespond(const CardButtonsOfficial()), isTrue);
      expect(cardButtonsRespond(view(CardButtonsState.allowed)), isTrue);
      expect(cardButtonsRespond(view(CardButtonsState.on)), isTrue);
      // Paused and waiting on Approve update already don't respond, so
      // removing it doesn't stop them (CardButtonsView.on is wider).
      expect(cardButtonsRespond(view(CardButtonsState.suspended)), isFalse);
      expect(
        cardButtonsRespond(view(CardButtonsState.endpointChanged)),
        isFalse,
      );
      expect(cardButtonsRespond(view(CardButtonsState.off)), isFalse);
      expect(cardButtonsRespond(view(CardButtonsState.notAllowed)), isFalse);
      expect(cardButtonsRespond(view(CardButtonsState.pendingReview)), isFalse);
      expect(cardButtonsRespond(view(CardButtonsState.noEndpoint)), isFalse);
      expect(cardButtonsRespond(null), isFalse);
    });
  });

  group('an MCP App', () {
    List<AppRemoveLineKind> kinds({int shared = 0, int personal = 0}) => _kinds(
      McpAppRemoveFacts(
        name: 'Notion',
        sharedAccounts: shared,
        personalAccounts: personal,
      ),
    );

    test('loses every agent and keeps its own content', () {
      expect(kinds(), [
        AppRemoveLineKind.agents,
        AppRemoveLineKind.mcpContentKept,
      ]);
      expect(
        appRemoveLines(
          const McpAppRemoveFacts(
            name: 'Notion',
            sharedAccounts: 0,
            personalAccounts: 0,
          ),
        ).last.value,
        'Notion',
      );
    });

    test('names the accounts it has, and only those', () {
      expect(kinds(shared: 2, personal: 3), [
        AppRemoveLineKind.agents,
        AppRemoveLineKind.mcpAccounts,
        AppRemoveLineKind.mcpContentKept,
      ]);
      expect(kinds(shared: 1), [
        AppRemoveLineKind.agents,
        AppRemoveLineKind.mcpSharedAccounts,
        AppRemoveLineKind.mcpContentKept,
      ]);
      expect(kinds(personal: 1), [
        AppRemoveLineKind.agents,
        AppRemoveLineKind.mcpPersonalAccounts,
        AppRemoveLineKind.mcpContentKept,
      ]);
    });

    test('never says its cards stop or its sign-ins end', () {
      final lines = kinds(shared: 1, personal: 1);
      expect(lines, isNot(contains(AppRemoveLineKind.signIns)));
      expect(lines, isNot(contains(AppRemoveLineKind.agentsAndCards)));
      expect(lines, isNot(contains(AppRemoveLineKind.keeps)));
    });
  });
}
