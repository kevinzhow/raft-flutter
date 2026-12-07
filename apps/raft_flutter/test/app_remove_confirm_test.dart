// Web 1.45 AppRemoveDialog.tsx: "Remove {app} from {server}?" says what
// removing the App actually does, one bullet per thing, then that it can be
// added again. Driven over a fake HTTP transport, so the bullets come from
// the App's entry as the server reads it and a failed removal keeps the
// dialog open with the server's words.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart' show RaftRecord;
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/integrations_views.dart';
import 'package:raft_ui/raft_ui.dart' show raftTheme;

import 'support/integ_fixture.dart';

const _agents = 'Every agent loses it at once.';
const _agentsAndCards =
    'Every agent loses it at once, and its cards in chat stop responding.';
const _bot = '@issue-bot is archived, and the tasks it claimed are released.';
const _promptText =
    'The text it adds to every agent’s system prompt is removed.';
const _signIns = 'Sign-ins to it with Raft on this server end.';
const _accessNotKept = 'Which agents can use it won’t be kept.';
const _officialOptOut =
    'Raft won’t add it back on its own: it stays removed until an owner or '
    'admin adds it again.';
const _keeps =
    'What it keeps itself stays with its developer (see Privacy and '
    'permissions).';
const _addAgain =
    'You can add it again later. Members will see it disappear from Apps.';

final _remove = find.byKey(const ValueKey('connected-app-installed-uninstall'));
final _confirm = find.byKey(
  const ValueKey('connected-app-uninstall-confirm-button'),
);
final _dialog = find.byKey(const ValueKey('connected-app-uninstall-dialog'));
final _detail = find.byKey(const ValueKey('connected-app-installed-detail'));

/// The installed App's row, with everything removing it would touch set.
Map<String, dynamic> _app({
  String grant = 'granted',
  bool offered = true,
  String? whenToUse = 'Use it for issues',
  Object? agentAccess = const {
    'allAgents': false,
    'mode': 'selected',
    'agentIds': ['a1'],
  },
  bool official = true,
}) => {
  'id': 'github',
  'clientId': 'client_github',
  'name': 'GitHub Issues',
  'description': 'Issues for agents',
  'publisherName': 'Octo Labs',
  'homepageUrl': 'https://example.com',
  'allowedScopes': const ['openid', 'profile'],
  'installedAt': '2026-12-01T00:00:00.000Z',
  'installationId': 'inst1',
  'privateShared': false,
  'publishStatus': 'published',
  'official': official,
  'appNotificationGroups': const <String>[],
  'appNotificationEvents': const <String>[],
  'whenToUse': ?whenToUse,
  'agentAccess': ?agentAccess,
  'bot': {'offered': offered, 'handle': 'issue-bot', 'grant': grant},
};

const _installation = {
  'requested_groups': <String>[],
  'approved_groups': ['server'],
  'approved_scopes': ['openid', 'profile'],
  'subscribed_events': <String>[],
  'effective_groups': ['server'],
  'effective_events': <String>[],
  'app_review_pending': false,
  'approval_required': false,
};

/// Its card buttons as the server reports them, or no section at all.
Object? _cardButtons(String? state) => state == null
    ? <String, Object?>{}
    : {
        'card_buttons': {
          'mode': 'allow',
          'state': state,
          'action_endpoint': 'https://example.com/cards',
          'allowed_action_endpoint': 'https://example.com/cards',
        },
      };

/// Opens the installed App's detail with the App row [row] answers.
Future<(WorkspaceController, IntegAdapter)> _open(
  WidgetTester t, {
  Map<String, dynamic> Function()? row,
  String? cardButtons = 'allowed',
  FutureOr<Object?> Function()? delete,
  Size size = const Size(1280, 2400),
  double textScale = 1,

  /// Holds the card-buttons read, so a test can act before it lands.
  Completer<Object?>? heldCards,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final (w, a) = (await t.runAsync(() => integFixture('owner')))!;
  addTearDown(w.dispose);
  final app = row ?? _app;
  a.routes['GET /integrations/marketplace'] = (_) => [app()];
  a.routes['GET /integrations/clients'] = (_) => <dynamic>[];
  a.routes['GET /integrations/overview'] = (_) => <dynamic>[];
  a.routes['GET /integrations/marketplace/github/install/app-notifications'] = (
    _,
  ) => _installation;
  a.routes['GET /integrations/clients/github/action-endpoint'] = (_) =>
      heldCards?.future ?? _cardButtons(cardButtons);
  a.routes['DELETE /integrations/marketplace/github/install'] = (_) =>
      delete == null ? <String, Object?>{} : delete();
  await t.pumpWidget(
    MaterialApp(
      theme: raftTheme(),
      builder: (context, page) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: page!,
      ),
      home: Scaffold(
        body: SingleChildScrollView(child: IntegrationsView(controller: w)),
      ),
    ),
  );
  await t.pumpAndSettle();
  await t.tap(find.byKey(const ValueKey('connected-app-item-github')));
  await t.pumpAndSettle();
  expect(_detail, findsOne);
  return (w, a);
}

Future<void> _openConfirm(WidgetTester t) async {
  await t.scrollUntilVisible(_remove, 200, scrollable: _detailScroll(t));
  await t.tap(_remove);
  await t.pumpAndSettle();
}

Finder _detailScroll(WidgetTester t) =>
    find.descendant(of: _detail, matching: find.byType(Scrollable)).first;

/// How many times the Apps list was read.
int _lists(IntegAdapter a) => a.calls
    .where(
      (call) =>
          call.method == 'GET' && call.path == '/integrations/marketplace',
    )
    .length;

int _deletes(IntegAdapter a) => a.calls
    .where(
      (call) =>
          call.method == 'DELETE' &&
          call.path == '/integrations/marketplace/github/install',
    )
    .length;

void main() {
  testWidgets('the Remove section says what it does, and names the App', (
    t,
  ) async {
    await _open(t, cardButtons: 'not_allowed');
    expect(
      find.text('Agents can’t use it anymore. You can add it again later.'),
      findsOne,
    );
    expect(find.text('Remove GitHub Issues'), findsOne);
  });

  testWidgets('the Remove section says its cards stop too, while they answer '
      'here now', (t) async {
    await _open(t, cardButtons: 'allowed');
    expect(
      find.text(
        'Agents can’t use it anymore, and its cards stop responding. You '
        'can add it again later.',
      ),
      findsOne,
    );
    expect(
      find.text('Agents can’t use it anymore. You can add it again later.'),
      findsNothing,
    );
  });

  testWidgets('it says what removing the App does, line by line', (t) async {
    await _open(t);
    await _openConfirm(t);
    expect(_dialog, findsOne);
    expect(find.text('Remove GitHub Issues from Test workspace?'), findsOne);
    for (final line in [
      _agentsAndCards,
      _bot,
      _promptText,
      _signIns,
      _accessNotKept,
      _officialOptOut,
      _keeps,
    ]) {
      expect(find.text(line), findsOne, reason: line);
    }
    expect(find.text(_agents), findsNothing);
    expect(find.text(_addAgain), findsOne);
    expect(
      find.descendant(of: _confirm, matching: find.text('Remove')),
      findsOne,
    );
  });

  testWidgets('an App with nothing else to lose names only what applies', (
    t,
  ) async {
    await _open(
      t,
      row: () => _app(
        grant: 'offered',
        whenToUse: null,
        agentAccess: const {'allAgents': true, 'mode': 'all'},
        official: false,
      ),
      cardButtons: 'not_allowed',
    );
    await _openConfirm(t);
    expect(find.text(_agents), findsOne);
    expect(find.text(_signIns), findsOne);
    expect(find.text(_keeps), findsOne);
    for (final line in [
      _agentsAndCards,
      _bot,
      _promptText,
      _accessNotKept,
      _officialOptOut,
    ]) {
      expect(find.text(line), findsNothing, reason: line);
    }
  });

  testWidgets('paused card buttons already do not respond, so it does not '
      'say they stop', (t) async {
    await _open(t, cardButtons: 'suspended');
    await _openConfirm(t);
    expect(find.text(_agents), findsOne);
    expect(find.text(_agentsAndCards), findsNothing);
  });

  testWidgets('the bullets come from the App\'s entry now, not from the '
      'record the detail opened with', (t) async {
    final (_, a) = await _open(t);
    expect(find.text(_bot), findsNothing);
    // The account was removed elsewhere; the page reads the App again.
    a.routes['GET /integrations/marketplace'] = (_) => [_app(grant: 'revoked')];
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    await _openConfirm(t);
    expect(find.text(_bot), findsNothing);
    expect(find.text(_agentsAndCards), findsOne);
  });

  testWidgets('Cancel has the focus, so Enter does not remove it', (t) async {
    final (_, a) = await _open(t);
    await _openConfirm(t);
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(_deletes(a), 0);
    expect(_dialog, findsNothing);
    expect(_detail, findsOne);
  });

  testWidgets('Remove removes it and closes the App', (t) async {
    final (_, a) = await _open(t);
    await _openConfirm(t);
    await t.tap(_confirm);
    await t.pumpAndSettle();
    expect(_deletes(a), 1);
    expect(_dialog, findsNothing);
    expect(_detail, findsNothing);
  });

  testWidgets('a failed removal stays in the dialog, with the server\'s '
      'words', (t) async {
    final (_, a) = await _open(
      t,
      delete: () => const IntegReply(409, {'error': 'Someone else has it'}),
    );
    await _openConfirm(t);
    await t.tap(_confirm);
    await t.pumpAndSettle();
    expect(_deletes(a), 1);
    expect(_dialog, findsOne);
    expect(find.text('Someone else has it'), findsOne);
    // Still the confirmation, not a half-removed App.
    expect(find.text(_agentsAndCards), findsOne);
  });

  testWidgets('a second Remove while one is running sends one request', (
    t,
  ) async {
    final held = Completer<Object?>();
    addTearDown(() {
      if (!held.isCompleted) held.complete(<String, Object?>{});
    });
    final (_, a) = await _open(t, delete: () => held.future);
    await _openConfirm(t);
    await t.tap(_confirm);
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(_confirm, warnIfMissed: false);
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(_deletes(a), 1);
    expect(find.text('Removing…'), findsOne);
  });

  testWidgets('the page moving to another server closes it and removes '
      'nothing', (t) async {
    final (w, a) = await _open(t);
    await _openConfirm(t);
    w.server = RaftRecord({'id': 's2', 'name': 'Other', 'role': 'owner'});
    w.notifyListeners();
    await t.pumpAndSettle();
    expect(_dialog, findsNothing);
    expect(_deletes(a), 0);
  });

  testWidgets('a removal the server accepts after the page moved leaves the '
      'server it moved to alone', (t) async {
    final held = Completer<Object?>();
    addTearDown(() {
      if (!held.isCompleted) held.complete(<String, Object?>{});
    });
    final (w, a) = await _open(t, delete: () => held.future);
    await _openConfirm(t);
    await t.tap(_confirm);
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(_deletes(a), 1);
    expect(find.text('Removing…'), findsOne);
    final listed = _lists(a);

    w.server = RaftRecord({'id': 's2', 'name': 'Other', 'role': 'owner'});
    w.notifyListeners();
    // The removal the page left behind is accepted only now.
    held.complete(<String, Object?>{});
    await t.idle();
    await t.pumpAndSettle();

    expect(_dialog, findsNothing);
    expect(
      _lists(a) - listed,
      1,
      reason: 'the server it moved to is read once, for itself',
    );
  });

  testWidgets('a card-buttons read that lands while the confirmation is open '
      'says its cards stop too', (t) async {
    final cards = Completer<Object?>();
    addTearDown(() {
      if (!cards.isCompleted) cards.complete(_cardButtons('allowed'));
    });
    await _open(t, heldCards: cards);
    await _openConfirm(t);
    expect(
      find.text(_agents),
      findsOne,
      reason: 'nothing read yet, so nothing is claimed about its cards',
    );
    cards.complete(_cardButtons('allowed'));
    await t.idle();
    await t.pumpAndSettle();
    expect(
      find.text(_agentsAndCards),
      findsOne,
      reason: 'the read says they answer here now',
    );
    expect(find.text(_agents), findsNothing);
  });

  testWidgets('an account archived while the confirmation is open takes its '
      'line away', (t) async {
    final (_, a) = await _open(t);
    await _openConfirm(t);
    expect(find.text(_bot), findsOne);
    // Its account is removed elsewhere; the page reads the App again.
    a.routes['GET /integrations/marketplace'] = (_) => [_app(grant: 'revoked')];
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(_dialog, findsOne, reason: 'the App is still this server\'s');
    expect(find.text(_bot), findsNothing);
    expect(find.text(_agentsAndCards), findsOne, reason: 'the rest stands');
  });

  testWidgets('the lines hold still while Remove is running, and follow the '
      'page again when it fails', (t) async {
    final held = Completer<Object?>();
    addTearDown(() {
      if (!held.isCompleted) held.complete(<String, Object?>{});
    });
    final (_, a) = await _open(t, delete: () => held.future);
    await _openConfirm(t);
    expect(find.text(_bot), findsOne);
    await t.tap(_confirm);
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    // Its account is removed elsewhere while the removal is still out.
    a.routes['GET /integrations/marketplace'] = (_) => [_app(grant: 'revoked')];
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.idle();
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(
      find.text(_bot),
      findsOne,
      reason: 'what was read stays until the removal it asked for answers',
    );
    held.complete(const IntegReply(409, {'error': 'Someone else has it'}));
    await t.idle();
    await t.pumpAndSettle();
    expect(_dialog, findsOne);
    expect(find.text('Someone else has it'), findsOne);
    expect(find.text(_bot), findsNothing, reason: 'it follows the page again');
  });

  testWidgets('the page unmounted while it is reading the Apps again throws '
      'nothing', (t) async {
    final held = Completer<Object?>();
    addTearDown(() {
      if (!held.isCompleted) held.complete(<Object>[]);
    });
    final (_, a) = await _open(t);
    a.routes['GET /integrations/marketplace'] = (_) => held.future;
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump();
    await t.pumpWidget(const SizedBox.shrink());
    held.complete(<Object>[]);
    await t.idle();
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });

  for (final scale in [1.0, 3.1]) {
    testWidgets('every line fits a phone at text scale $scale', (t) async {
      await _open(
        t,
        // Every line, with the account's own card kept out of the detail
        // behind it: that card overflows a phone at 3.1x by itself
        // (connected_app_bot.dart:294, another row's section), and Remove
        // reads `bot.grant` alone, as Web's uninstallLines does.
        row: () => _app(offered: false),
        size: const Size(360, 800),
        textScale: scale,
      );
      await _openConfirm(t);
      expect(_dialog, findsOne);
      expect(find.text(_bot), findsOne);
      expect(t.takeException(), isNull, reason: 'nothing overflows');
      // The whole list never fits at 3.1x: the dialog scrolls it.
      final last = find.text(_keeps);
      await t.scrollUntilVisible(
        last,
        100,
        scrollable: find
            .descendant(of: _dialog, matching: find.byType(Scrollable))
            .first,
      );
      expect(last, findsOne);
      expect(t.takeException(), isNull, reason: 'nothing overflows');
    });
  }
}
