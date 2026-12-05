// Web v1.45 ReferralSourcePrompt (flag referral_source_prompt_v0): "How did
// you hear about Raft?" for a new account the owner setup survey never
// reached. The rule as a table, then the card through the real host, gate
// and client: no network.
import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/raft_location.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/referral_source_prompt.dart';
import 'package:raft_flutter/features/server_setup_gate.dart';
import 'package:raft_ui/raft_ui.dart';

final _now = DateTime.utc(2026, 12, 6, 12);

RaftRecord _user([Map<String, dynamic> fields = const {}]) => RaftRecord({
  'id': 'u1',
  'referralSource': null,
  'referralSourceSkippedAt': null,
  'profileSetupCompletedAt': '2026-12-01T09:00:00.000Z',
  ...fields,
});

ReferralSourcePromptFacts _facts({
  bool flagEnabled = true,
  RaftRecord? user,
  bool noUser = false,
  String? serverRole = 'member',
  bool setupSuppressed = false,
  bool displayStylePending = false,
  bool announcementPending = false,
  bool settingsPage = false,
  String? dismissedForUserId,
}) => (
  flagEnabled: flagEnabled,
  user: noUser ? null : user ?? _user(),
  serverRole: serverRole,
  setupSuppressed: setupSuppressed,
  displayStylePending: displayStylePending,
  announcementPending: announcementPending,
  settingsPage: settingsPage,
  dismissedForUserId: dismissedForUserId,
  now: _now,
);

class _Adapter implements HttpClientAdapter {
  final calls = <RequestOptions>[];
  final statuses = <String, int>{};
  final Map<String, FutureOr<dynamic> Function(RequestOptions)> routes = {};
  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? s,
    Future<void>? c,
  ) async {
    calls.add(o);
    final key = '${o.method} ${o.path}';
    final route = statuses.containsKey(key) ? null : routes[key];
    final data = route == null
        ? {'error': 'Unexpected endpoint'}
        : await route(o);
    return ResponseBody.fromString(
      jsonEncode(data),
      statuses[key] ?? (route == null ? 404 : 200),
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}

  List<Object?> sent(String method, String path) => [
    for (final c in calls)
      if (c.method == method && c.path == path) c.data,
  ];
}

Future<(WorkspaceController, _Adapter)> _boot({
  required bool flag,
  String role = 'member',
}) async {
  final a = _Adapter();
  var user = <String, dynamic>{
    'id': 'u1',
    'referralSource': null,
    'referralSourceSkippedAt': null,
    'profileSetupCompletedAt': DateTime.now()
        .toUtc()
        .subtract(const Duration(days: 2))
        .toIso8601String(),
  };
  a.routes['POST /auth/login'] = (_) => {
    'accessToken': 'fixture-only',
    'refreshToken': 'fixture-only',
    'user': user,
  };
  a.routes['GET /auth/me'] = (_) => user;
  a.routes['PATCH /auth/me'] = (o) {
    final body = Map<String, dynamic>.from(o.data as Map);
    user = {
      ...user,
      'referralSource': ?body['referralSource'],
      if (body['referralSourceSkipped'] == true)
        'referralSourceSkippedAt': '2026-12-06T12:00:00.000Z',
    };
    return user;
  };
  a.routes['POST /feature-flags/evaluate'] = (_) => {
    'evaluations': [
      {'key': 'referral_source_prompt_v0', 'enabled': flag},
    ],
  };
  a.routes['GET /servers/s1/setup-projection'] = (_) => {
    'phase': null,
    'surface': null,
    'blocksChat': false,
  };
  final client = RaftClient(
    origin: 'https://example.invalid',
    sessionStore: MemorySessionStore(),
    transport: Dio()..httpClientAdapter = a,
  );
  await client.login('fixture', 'fixture');
  client.selectServer('s1');
  final w = WorkspaceController(client);
  w.server = RaftRecord({
    'id': 's1',
    'name': 'Launch',
    'slug': 'launch',
    'role': role,
  });
  w.servers = [w.server!];
  return (w, a);
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<(WorkspaceController, _Adapter)> _mount(
  WidgetTester t, {
  bool flag = true,
  Size size = const Size(1280, 900),
  List<String>? settingsPath,
  String role = 'member',
}) async {
  final (w, a) = (await t.runAsync(() => _boot(flag: flag, role: role)))!;
  addTearDown(w.dispose);
  if (settingsPath != null) {
    // Reading the location binds the navigation to the server first.
    w.navigation.navigate(
      RaftLocation.at(
        serverSlug: w.location.serverSlug,
        route: RaftRoute.settings,
        settingsPath: settingsPath,
      ),
    );
  }
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = size;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      theme: raftTheme(),
      builder: (context, child) => RaftToastHost(child: child!),
      home: Scaffold(
        // The workspace fills the window, as it does in the app.
        body: SizedBox.expand(
          child: ReferralSourcePromptHost(
            controller: w,
            child: ServerSetupGate(
              controller: w,
              child: const Text('Conversation'),
            ),
          ),
        ),
      ),
    ),
  );
  await _settle(t);
  return (w, a);
}

const _title = 'How did you hear about Raft?';

void main() {
  setUp(ReferralSourcePromptSession.debugReset);

  group('the rule', () {
    final rows = <String, (ReferralSourcePromptFacts, bool)>{
      'a new member of a server': (_facts(), true),
      'an admin': (_facts(serverRole: 'admin'), true),
      'the flag is off': (_facts(flagEnabled: false), false),
      'signed out': (_facts(noUser: true), false),
      'answered': (_facts(user: _user({'referralSource': 'search'})), false),
      'skipped': (
        _facts(user: _user({'referralSourceSkippedAt': '2026-12-02T00:00Z'})),
        false,
      ),
      'an account older than 30 days': (
        _facts(user: _user({'profileSetupCompletedAt': '2026-11-01T00:00Z'})),
        false,
      ),
      'exactly 30 days old': (
        _facts(user: _user({'profileSetupCompletedAt': '2026-11-06T12:00Z'})),
        true,
      ),
      'no setup stamp': (
        _facts(user: _user({'profileSetupCompletedAt': null})),
        false,
      ),
      'an unreadable stamp': (
        _facts(user: _user({'profileSetupCompletedAt': 'soon'})),
        false,
      ),
      'not in a server': (_facts(serverRole: null), false),
      'a guest': (_facts(serverRole: 'guest'), false),
      'setup owed or seen': (_facts(setupSuppressed: true), false),
      'the display style is owed': (_facts(displayStylePending: true), false),
      'an announcement waits': (_facts(announcementPending: true), false),
      'on a Settings page': (_facts(settingsPage: true), false),
      'closed by this person': (_facts(dismissedForUserId: 'u1'), false),
      'closed by another account': (_facts(dismissedForUserId: 'u2'), true),
    };
    for (final MapEntry(key: name, value: (facts, shown)) in rows.entries) {
      test(name, () => expect(shouldShowReferralSourcePrompt(facts), shown));
    }

    test('Submit sends the trimmed text only for Other', () {
      expect(referralSourceAnswerFields('other', '  A meetup  '), {
        'referralSource': 'other',
        'referralSourceOther': 'A meetup',
      });
      expect(referralSourceAnswerFields('other', '   '), {
        'referralSource': 'other',
      });
      expect(referralSourceAnswerFields('search', 'ignored'), {
        'referralSource': 'search',
      });
      expect(
        referralSourceAnswerFields('other', 'x' * 250)['referralSourceOther'],
        'x' * 200,
      );
    });
  });

  group('the card', () {
    testWidgets('a new member answers it once', (t) async {
      final (_, a) = await _mount(t);
      expect(find.text(_title), findsOneWidget);
      expect(find.text('Conversation'), findsOneWidget);
      final submit = find.byKey(const Key('referral-source-prompt-submit'));
      expect(t.widget<RaftButton>(submit).onPressed, isNull);

      await t.tap(find.byKey(const Key('referral-source-prompt-option-other')));
      await t.pump();
      await t.enterText(
        find.byKey(const Key('referral-source-prompt-other')),
        '  A meetup ',
      );
      await t.tap(submit);
      await _settle(t);
      expect(a.sent('PATCH', '/auth/me'), [
        {'referralSource': 'other', 'referralSourceOther': 'A meetup'},
      ]);
      expect(find.text(_title), findsNothing);
    });

    testWidgets('Skip declines it for good', (t) async {
      final (_, a) = await _mount(t);
      await t.tap(find.byKey(const Key('referral-source-prompt-skip')));
      await _settle(t);
      expect(a.sent('PATCH', '/auth/me'), [
        {'referralSourceSkipped': true},
      ]);
      expect(find.text(_title), findsNothing);
    });

    testWidgets('the close button is only "not now": nothing is written', (
      t,
    ) async {
      final (_, a) = await _mount(t);
      await t.tap(find.byKey(const Key('referral-source-prompt-close')));
      await _settle(t);
      expect(find.text(_title), findsNothing);
      expect(a.sent('PATCH', '/auth/me'), isEmpty);
    });

    testWidgets('Escape is "not now" too', (t) async {
      final (_, a) = await _mount(t);
      await t.tap(find.byKey(const Key('referral-source-prompt-option-other')));
      await t.pump();
      await t.tap(find.byKey(const Key('referral-source-prompt-other')));
      await t.pump();
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await _settle(t);
      expect(find.text(_title), findsNothing);
      expect(a.sent('PATCH', '/auth/me'), isEmpty);
    });

    testWidgets('a failed save says so and keeps the card', (t) async {
      final (_, a) = await _mount(t);
      a.statuses['PATCH /auth/me'] = 500;
      await t.tap(
        find.byKey(const Key('referral-source-prompt-option-search')),
      );
      await t.pump();
      await t.tap(find.byKey(const Key('referral-source-prompt-submit')));
      await _settle(t);
      expect(
        find.text("Couldn't save your answers. Try again."),
        findsOneWidget,
      );
      expect(find.text(_title), findsOneWidget);
    });

    testWidgets('nothing while the flag is off', (t) async {
      final (_, a) = await _mount(t, flag: false);
      expect(find.text(_title), findsNothing);
      expect(a.sent('POST', '/feature-flags/evaluate'), hasLength(1));
    });

    // Web hides it on the whole /s/<slug>/settings prefix; the app names
    // some Settings pages as their own sections.
    for (final page in [
      ['billing'],
      ['server'],
      ['administration'],
      <String>[],
    ]) {
      testWidgets('not on Settings ${page.join('/')}', (t) async {
        late WorkspaceController w;
        // An owner, who may open every one of those pages.
        (w, _) = await _mount(t, settingsPath: page, role: 'owner');
        expect(w.location.route, RaftRoute.settings);
        expect(find.text(_title), findsNothing);
      });
    }

    testWidgets('an answer that lands after an account switch is dropped', (
      t,
    ) async {
      final (w, a) = await _mount(t);
      final answer = Completer<Object?>();
      final patch = a.routes['PATCH /auth/me']!;
      a.routes['PATCH /auth/me'] = (o) async {
        await answer.future;
        return patch(o);
      };
      await t.tap(
        find.byKey(const Key('referral-source-prompt-option-search')),
      );
      await t.pump();
      await t.tap(find.byKey(const Key('referral-source-prompt-submit')));
      await t.pump();
      // Another account takes over while the answer is out.
      w.client.user = RaftRecord({'id': 'u2'});
      answer.complete(null);
      await _settle(t);
      expect(w.client.user?.id, 'u2');
      expect(w.client.user?.json.containsKey('referralSource'), isFalse);
    });

    testWidgets('fits a phone', (t) async {
      await _mount(t, size: const Size(360, 640));
      expect(find.text(_title), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  });
}
