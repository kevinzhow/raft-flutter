// The setup gate's steps after Create Cindy (Web v1.45
// ServerSetupProjectionGate: survey, Pro offer, display style, handoff),
// driven through the real gate and client: no network.
import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/device_preferences.dart';
import 'package:raft_flutter/data/onboarding_display_style.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/server_setup_gate.dart';
import 'package:raft_flutter/platform/web_billing.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    // A forced status is a failure: the route never runs (nothing changes).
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

  int count(String method, String path) =>
      calls.where((c) => c.method == method && c.path == path).length;
}

/// A signed-in owner of server s1 whose setup is done; [post] is what the
/// server still owes after it (survey, Pro step, handoff).
Future<(WorkspaceController, _Adapter)> _fixture(
  WidgetTester t, {
  required Map<String, bool> post,
  Map<String, dynamic> user = const {},
  Map<String, dynamic> projection = const {},
  String role = 'owner',
}) async {
  final (w, a) = (await t.runAsync(
    () => _boot(post: post, user: user, extra: projection, role: role),
  ))!;
  addTearDown(w.dispose);
  return (w, a);
}

Future<(WorkspaceController, _Adapter)> _boot({
  required Map<String, bool> post,
  required Map<String, dynamic> user,
  required Map<String, dynamic> extra,
  required String role,
}) async {
  final a = _Adapter();
  a.routes['POST /auth/login'] = (_) => {
    'accessToken': 'fixture-only',
    'refreshToken': 'fixture-only',
    'user': {'id': 'alice', ...user},
  };
  final state = {...post};
  Map<String, dynamic> projection() => {
    'phase': 'complete',
    'surface': 'complete',
    'blocksChat': false,
    'postSetup': state,
    ...extra,
  };
  a.routes['GET /servers/s1/setup-projection'] = (_) => projection();
  a.routes['POST /servers/s1/setup-upgrade-prompt'] = (_) {
    state['upgradePending'] = false;
    return projection();
  };
  a.routes['POST /servers/s1/setup-handoff'] = (_) {
    state['handoffPending'] = false;
    return projection();
  };
  a.routes['GET /billing/subscription'] = (_) => {
    'plan': 'free',
    'pricing': 'seat_v1',
    'usage': {'humans': 1, 'agents': 1, 'universalSeats': 1.1},
    'permissions': {'canReadBillingSummary': true, 'canManageBilling': true},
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
    'plan': 'free',
  });
  w.servers = [w.server!];
  return (w, a);
}

Future<void> _mount(
  WidgetTester t,
  WorkspaceController w, {
  Size size = const Size(1280, 1000),
  ValueChanged<RaftAppearance>? onAppearance,
}) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = size;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      theme: raftTheme(),
      builder: (context, child) => RaftToastHost(child: child!),
      home: Scaffold(
        body: ServerSetupGate(
          controller: w,
          appearance: const RaftAppearance(mode: ThemeMode.light),
          onAppearance: onAppearance ?? (_) {},
          child: const Text('Conversation'),
        ),
      ),
    ),
  );
  await _settle(t);
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// The app on a computer (flutter_test runs as Android otherwise).
final _desktop = TargetPlatformVariant.only(TargetPlatform.macOS);

const _proTitle = 'Start your team on Pro';
const _handoffTitle = 'Cindy takes it from here';
const _styleTitle = 'Choose your display style';
const _eyebrow = 'Set up your server';

void main() {
  late List<Uri> opened;
  final savedLauncher = webBillingLauncher;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    DevicePreferences.adopt(await SharedPreferences.getInstance());
    OnboardingDisplayStyle.debugResetSession();
    opened = [];
    webBillingLauncher = (uri) async {
      opened.add(uri);
      return true;
    };
  });
  tearDown(() {
    webBillingLauncher = savedLauncher;
    DevicePreferences.reset();
  });

  group('W45-14-07 the Pro step', () {
    const owed = {
      'surveyPending': false,
      'upgradePending': true,
      'handoffPending': true,
    };

    testWidgets('a Free server is offered Pro before the handoff', (t) async {
      final (w, a) = await _fixture(t, post: owed);
      await _mount(t, w);
      expect(find.text(_proTitle), findsOneWidget);
      expect(find.text(_handoffTitle), findsNothing);
      expect(find.text(r'$8.80'), findsOneWidget);
      expect(
        find.text('In use on this server: 1.1 seats, rounded up to 2.'),
        findsOneWidget,
      );

      await t.tap(find.byKey(const Key('server-setup-upgrade-not-now')));
      await _settle(t);
      expect(a.count('POST', '/servers/s1/setup-upgrade-prompt'), 1);
      expect(opened, isEmpty);
      expect(find.text(_proTitle), findsNothing);
      expect(find.text(_handoffTitle), findsOneWidget);
    }, variant: _desktop);

    testWidgets('Upgrade answers the step and opens the Web to pay', (t) async {
      final (w, a) = await _fixture(t, post: owed);
      await _mount(t, w);
      await t.tap(find.byKey(const Key('server-setup-upgrade-checkout')));
      await _settle(t);
      expect(a.count('POST', '/servers/s1/setup-upgrade-prompt'), 1);
      expect(opened, [
        webBillingUri(
          coordinator: w.client.origin,
          slug: 'launch',
          gate: WebBillingGate.general,
        ),
      ]);
      expect(find.text(_handoffTitle), findsOneWidget);
    }, variant: _desktop);

    testWidgets('a failed answer keeps the step for another try', (t) async {
      final (w, a) = await _fixture(t, post: owed);
      a.statuses['POST /servers/s1/setup-upgrade-prompt'] = 500;
      await _mount(t, w);
      await t.tap(find.byKey(const Key('server-setup-upgrade-not-now')));
      await _settle(t);
      // The step comes back on the next read rather than trapping them.
      expect(a.count('POST', '/servers/s1/setup-upgrade-prompt'), 1);
      expect(find.text(_proTitle), findsOneWidget);
      expect(
        find.byKey(const Key('server-setup-upgrade-not-now')),
        findsOneWidget,
      );
    }, variant: _desktop);

    testWidgets(
      'the in-app setup on a phone skips it',
      (t) async {
        final (w, a) = await _fixture(t, post: owed);
        await _mount(t, w, size: const Size(390, 844));
        expect(find.text(_proTitle), findsNothing);
        expect(find.text(_handoffTitle), findsOneWidget);
        expect(a.count('POST', '/servers/s1/setup-upgrade-prompt'), 0);
      },
      variant: TargetPlatformVariant({
        TargetPlatform.iOS,
        TargetPlatform.android,
      }),
    );

    testWidgets('a browser that cannot open keeps the step', (t) async {
      final (w, a) = await _fixture(t, post: owed);
      webBillingLauncher = (uri) async {
        opened.add(uri);
        return false;
      };
      await _mount(t, w);
      await t.tap(find.byKey(const Key('server-setup-upgrade-checkout')));
      await _settle(t);
      expect(opened, hasLength(1));
      expect(a.count('POST', '/servers/s1/setup-upgrade-prompt'), 0);
      expect(find.text('Could not open this address.'), findsOneWidget);
      expect(find.text(_proTitle), findsOneWidget);
      // Another try is possible.
      final upgrade = t.widget<RaftButton>(
        find.byKey(const Key('server-setup-upgrade-checkout')),
      );
      expect(upgrade.label, 'Upgrade to Pro');
      expect(upgrade.onPressed, isNotNull);
    }, variant: _desktop);

    testWidgets('an answer still out on one server does not hold another', (
      t,
    ) async {
      final (w, a) = await _fixture(t, post: owed);
      final answer = Completer<void>();
      final post = a.routes['POST /servers/s1/setup-upgrade-prompt']!;
      a.routes['POST /servers/s1/setup-upgrade-prompt'] = (o) async {
        await answer.future;
        return post(o);
      };
      a.routes['GET /servers/s2/setup-projection'] =
          a.routes['GET /servers/s1/setup-projection']!;
      await _mount(t, w);
      await t.tap(find.byKey(const Key('server-setup-upgrade-not-now')));
      await t.pump();
      // While s1's answer is out, the owner moves to s2, whose step is owed.
      w.server = RaftRecord({
        'id': 's2',
        'name': 'Second',
        'slug': 'second',
        'role': 'owner',
        'plan': 'free',
      });
      // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
      w.notifyListeners();
      await _settle(t);
      expect(find.text(_proTitle), findsOneWidget);
      final later = t.widget<RaftButton>(
        find.byKey(const Key('server-setup-upgrade-not-now')),
      );
      expect(later.onPressed, isNotNull);
      // s1's late answer does not touch s2's step.
      answer.complete();
      await _settle(t);
      expect(find.text(_proTitle), findsOneWidget);
    }, variant: _desktop);

    testWidgets('fits a narrow window', (t) async {
      final (w, _) = await _fixture(t, post: owed);
      await _mount(t, w, size: const Size(480, 760));
      expect(find.text(_proTitle), findsOneWidget);
      expect(t.takeException(), isNull);
    }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
  });

  group('W45-14-08 the display style', () {
    const handoff = {
      'surveyPending': false,
      'upgradePending': false,
      'handoffPending': true,
    };

    testWidgets('a new owner picks it after the survey, before the handoff', (
      t,
    ) async {
      OnboardingDisplayStyle.markPending();
      final picked = <ThemeMode>[];
      final (w, _) = await _fixture(t, post: handoff);
      await _mount(t, w, onAppearance: (a) => picked.add(a.mode));
      expect(find.text(_styleTitle), findsOneWidget);
      expect(find.text(_eyebrow), findsOneWidget);
      expect(
        find.text(
          'Only changes what you see. You can change it anytime in Settings.',
        ),
        findsOneWidget,
      );
      expect(find.text(_handoffTitle), findsNothing);

      // Picking applies at once: the app behind restyles as the preview.
      await t.tap(find.byKey(const ValueKey('appearance-theme-dark')));
      await t.pump();
      expect(picked, [ThemeMode.dark]);
      expect(OnboardingDisplayStyle.pending, isTrue);

      await t.tap(find.byKey(const Key('server-setup-display-style-continue')));
      await _settle(t);
      expect(OnboardingDisplayStyle.pending, isFalse);
      expect(
        DevicePreferences.current!.getString(OnboardingDisplayStyle.storageKey),
        'done',
      );
      expect(find.text(_styleTitle), findsNothing);
      expect(find.text(_handoffTitle), findsOneWidget);
    });

    testWidgets('an account set up before it shipped is never asked', (
      t,
    ) async {
      final (w, _) = await _fixture(t, post: handoff);
      await _mount(t, w);
      expect(find.text(_styleTitle), findsNothing);
      expect(find.text(_handoffTitle), findsOneWidget);
    });

    testWidgets('the survey and the Pro step come first', (t) async {
      OnboardingDisplayStyle.markPending();
      final (w, _) = await _fixture(
        t,
        post: {...handoff, 'upgradePending': true},
      );
      await _mount(t, w);
      expect(find.text(_proTitle), findsOneWidget);
      expect(find.text(_styleTitle), findsNothing);
      await t.tap(find.byKey(const Key('server-setup-upgrade-not-now')));
      await _settle(t);
      expect(find.text(_styleTitle), findsOneWidget);
    }, variant: _desktop);

    testWidgets('an invited member picks it once, without the setup eyebrow', (
      t,
    ) async {
      OnboardingDisplayStyle.markPending();
      final (w, _) = await _fixture(
        t,
        role: 'member',
        post: const {},
        projection: const {'phase': null, 'surface': null},
      );
      await _mount(t, w);
      expect(find.text(_styleTitle), findsOneWidget);
      expect(find.text(_eyebrow), findsNothing);
      expect(find.text('Switch server'), findsNothing);
      await t.tap(find.byKey(const Key('server-setup-display-style-continue')));
      await _settle(t);
      expect(find.text(_styleTitle), findsNothing);
      expect(find.text('Conversation'), findsOneWidget);
    });

    testWidgets('a deferred setup keeps its resume bar instead', (t) async {
      OnboardingDisplayStyle.markPending();
      final (w, _) = await _fixture(
        t,
        post: const {},
        projection: const {'phase': 'deferred', 'surface': 'computer_runtime'},
      );
      await _mount(t, w);
      expect(find.text(_styleTitle), findsNothing);
      expect(find.text('Conversation'), findsOneWidget);
    });

    testWidgets('fits a phone', (t) async {
      OnboardingDisplayStyle.markPending();
      final (w, _) = await _fixture(t, post: handoff);
      await _mount(t, w, size: const Size(390, 844));
      expect(find.text(_styleTitle), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  });

  group('W45-14-09 the survey', () {
    testWidgets('starts from the answer already on the account', (t) async {
      final (w, a) = await _fixture(
        t,
        post: const {'surveyPending': true, 'handoffPending': true},
        user: const {
          'referralSource': 'other',
          'referralSourceOther': 'A meetup',
        },
      );
      Object? sent;
      a.routes['PATCH /auth/me'] = (o) {
        sent = o.data;
        return {'id': 'alice'};
      };
      a.routes['GET /auth/me'] = (_) => {'id': 'alice'};
      await _mount(t, w);
      expect(find.text('A meetup'), findsOneWidget);
      // Only the role is left to pick.
      await t.tap(find.byKey(const Key('signup-role-founder')));
      await t.pump();
      await t.tap(find.byKey(const Key('server-setup-survey-continue')));
      await _settle(t);
      expect(sent, {
        'signupRole': 'founder',
        'referralSource': 'other',
        'referralSourceOther': 'A meetup',
      });
    });

    testWidgets('an unknown stored source is not chosen', (t) async {
      final (w, a) = await _fixture(
        t,
        post: const {'surveyPending': true, 'handoffPending': true},
        user: const {'referralSource': 'carrier_pigeon'},
      );
      await _mount(t, w);
      await t.tap(find.byKey(const Key('signup-role-founder')));
      await t.pump();
      await t.tap(find.byKey(const Key('server-setup-survey-continue')));
      await _settle(t);
      expect(a.count('PATCH', '/auth/me'), 0);
    });
  });
}
