// The setup gate's computer/runtime step (Web v1.45
// ServerSetupComputerRuntimeStep, RuntimesNotReportedHint,
// ServerSetupRuntimeRows) driven through the real gate, client and
// runtime-auth reads: no network.
import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/raft_location.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/data/workspace_entity_directory.dart';
import 'package:raft_flutter/features/computer_runtime_sign_in_dialog.dart';
import 'package:raft_flutter/features/computer_runtime_sign_in_notice.dart'
    show runtimeAuthClientOf;
import 'package:raft_flutter/features/server_setup_gate.dart';
import 'package:raft_ui/raft_ui.dart';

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
    final route = routes['${o.method} ${o.path}'];
    final data = route == null
        ? {'error': 'Unexpected endpoint'}
        : await route(o);
    return ResponseBody.fromString(
      jsonEncode(data),
      statuses['${o.method} ${o.path}'] ?? (route == null ? 404 : 200),
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Future<(WorkspaceController, _Adapter)> _fixture(String role) async {
  final a = _Adapter();
  a.routes['POST /auth/login'] = (_) => {
    'accessToken': 'fixture-only',
    'refreshToken': 'fixture-only',
    'user': {'id': 'alice'},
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

Map<String, dynamic> _option(
  String id, {
  bool available = false,
  Map<String, dynamic>? capabilities,
}) => {
  'runtimeId': id,
  'capabilityStatus': available ? 'available' : 'unavailable',
  'canSelectInThisContext': available,
  'raftCapabilities': ?capabilities,
};

/// Server [server] (s1) on its computer step, with computer [machine] (m1,
/// "Studio Mac").
void _setup(
  _Adapter a, {
  String server = 's1',
  String machine = 'm1',
  String machineName = 'Studio Mac',
  required String runtimeStatus,
  List<Map<String, dynamic>> options = const [],
  Map<String, dynamic>? detection,
  Map<String, dynamic>? creator,
  List<String> exits = const ['reset'],
}) {
  a.routes['GET /servers/$server/setup-projection'] = (_) => {
    'phase': 'in_progress',
    'surface': 'computer_runtime',
    'blocksChat': true,
    'allowedExits': exits,
    'computerStatus': 'online',
    'hasConnectedComputer': true,
    'runtimeStatus': runtimeStatus,
    'runtimeOptions': options,
  };
  a.routes['GET /servers/$server/machines'] = (_) => {
    'machines': [
      {
        'id': machine,
        'name': machineName,
        'status': 'online',
        'isComputer': true,
        'runtimes': [
          for (final o in options)
            if (o['capabilityStatus'] == 'available') o['runtimeId'],
        ],
        'runtimeDetection': ?detection,
        'creator': ?creator,
      },
    ],
  };
}

Widget _host(Widget child) => MaterialApp(
  theme: raftTheme(),
  home: Scaffold(body: child),
);

Future<WorkspaceController> _mount(
  WidgetTester t,
  WorkspaceController w, {
  Size size = const Size(1280, 1000),
}) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = size;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    _host(ServerSetupGate(controller: w, child: const Text('Conversation'))),
  );
  await _settle(t);
  return w;
}

/// The owner moves the workspace to server [id] (the gate stays mounted).
Future<void> _switchTo(WidgetTester t, WorkspaceController w, String id) async {
  w.client.selectServer(id);
  w.server = RaftRecord({'id': id, 'name': 'Lab', 'slug': id, 'role': 'owner'});
  w.servers = [w.server!];
  w.notifyListeners();
  await _settle(t);
}

/// The calls made from [mark] on whose path is [path].
int _callsTo(_Adapter a, String method, String path, {int mark = 0}) => a.calls
    .skip(mark)
    .where((c) => c.method == method && c.path == path)
    .length;

/// The progress log keeps a spinner running: pump instead of settling.
Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await t.pump(const Duration(milliseconds: 100));
  }
}

const _quiet =
    "Studio Mac is online but hasn't listed its runtimes yet. Restart Raft Computer there.";
const _incomplete = "Runtime detection didn't finish.";
const _notAllowed =
    "Ask this Computer's creator or someone with the Edit Machines capability to check again.";
final _checkAgain = find.byKey(
  const ValueKey('onboarding-runtimes-check-again'),
);
final _hint = find.byKey(const ValueKey('onboarding-runtimes-not-reported'));
final _startOver = find.byKey(const ValueKey('onboarding-runtimes-start-over'));

void main() {
  group('W45-14-02 runtimes not reported', () {
    testWidgets('an older Computer that stays quiet gets the hint after 15 s, '
        'and Check again asks it to detect again', (t) async {
      final (w, a) = (await t.runAsync(() => _fixture('owner')))!;
      addTearDown(w.dispose);
      _setup(a, runtimeStatus: 'unknown');
      a.routes['POST /servers/s1/machines/m1/runtimes/rescan'] = (_) => {
        'accepted': true,
      };
      await _mount(t, w);
      expect(find.text('Detecting runtime…'), findsOneWidget);
      await t.pump(const Duration(seconds: 14));
      expect(_hint, findsNothing);
      await t.pump(const Duration(seconds: 1));
      expect(_hint, findsOneWidget);
      expect(find.text(_quiet), findsOneWidget);
      expect(_startOver, findsOneWidget);
      await t.tap(_checkAgain);
      await _settle(t);
      expect(
        a.calls.where(
          (c) => c.path == '/servers/s1/machines/m1/runtimes/rescan',
        ),
        hasLength(1),
      );
      // Waiting for the Computer's answer: detecting, no hint.
      expect(_hint, findsNothing);
      expect(find.text('Detecting runtime…'), findsOneWidget);
      // No answer within 10 s: the hint is back at once.
      await t.pump(const Duration(seconds: 10));
      expect(_hint, findsOneWidget);
    });

    testWidgets('a detection that did not finish shows at once', (t) async {
      final (w, a) = (await t.runAsync(() => _fixture('owner')))!;
      addTearDown(w.dispose);
      _setup(
        a,
        runtimeStatus: 'unknown',
        detection: {'status': 'incomplete', 'updatedAtMs': 1},
      );
      await _mount(t, w);
      expect(find.text(_incomplete), findsOneWidget);
      expect(_checkAgain, findsOneWidget);
    });

    testWidgets('a Computer still detecting shows no hint', (t) async {
      final (w, a) = (await t.runAsync(() => _fixture('owner')))!;
      addTearDown(w.dispose);
      _setup(
        a,
        runtimeStatus: 'not_ready',
        detection: {'status': 'pending', 'updatedAtMs': 1},
      );
      await _mount(t, w);
      await t.pump(const Duration(seconds: 20));
      expect(_hint, findsNothing);
      expect(find.text('Detecting runtime…'), findsOneWidget);
      expect(find.text('No usable runtime yet'), findsNothing);
    });

    testWidgets('who may not ask the Computer is told whom to ask', (t) async {
      final (w, a) = (await t.runAsync(() => _fixture('member')))!;
      addTearDown(w.dispose);
      _setup(
        a,
        runtimeStatus: 'unknown',
        detection: {'status': 'incomplete', 'updatedAtMs': 1},
        creator: {'id': 'bob'},
        exits: const [],
      );
      await _mount(t, w);
      expect(find.text(_incomplete, findRichText: true), findsNothing);
      expect(
        find.textContaining(_notAllowed, findRichText: true),
        findsOneWidget,
      );
      expect(_checkAgain, findsNothing);
      expect(_startOver, findsNothing);
    });

    testWidgets('a refused Check again says whom to ask instead', (t) async {
      final (w, a) = (await t.runAsync(() => _fixture('owner')))!;
      addTearDown(w.dispose);
      _setup(
        a,
        runtimeStatus: 'unknown',
        detection: {'status': 'incomplete', 'updatedAtMs': 1},
      );
      a.routes['POST /servers/s1/machines/m1/runtimes/rescan'] = (_) => {
        'error': 'Forbidden',
      };
      a.statuses['POST /servers/s1/machines/m1/runtimes/rescan'] = 403;
      await _mount(t, w);
      await t.tap(_checkAgain);
      await _settle(t);
      expect(_checkAgain, findsNothing);
      expect(
        find.textContaining(_notAllowed, findRichText: true),
        findsOneWidget,
      );
    });
  });

  group('W45-14-03 runtime signed out on the Computer', () {
    testWidgets('every usable runtime signed out puts the person on Sign in', (
      t,
    ) async {
      final (w, a) = (await t.runAsync(() => _fixture('owner')))!;
      addTearDown(w.dispose);
      _setup(
        a,
        runtimeStatus: 'ready_recommended',
        options: [_option('claude', available: true), _option('codex')],
      );
      a.routes['GET /servers/s1/machines/m1/runtime-auth'] = (_) => {
        'availability': 'ok',
        'canAct': true,
        'status': {
          'runtimes': {
            'claude': {'kind': 'logged_out'},
          },
        },
      };
      await _mount(t, w);
      expect(find.text('Sign in to a runtime'), findsOneWidget);
      expect(
        find.text(
          "The runtimes on Studio Mac aren't signed in yet. Sign in to one so Cindy can start.",
        ),
        findsOneWidget,
      );
      expect(find.text('Detected · not signed in'), findsOneWidget);
      expect(
        find.text('Runtime detected: Claude Code (not signed in).'),
        findsOneWidget,
      );
      // The preferred row is open on the picker's notice with Sign in.
      expect(
        find.byKey(const ValueKey('runtime-picker-not-signed-in')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('runtime-picker-sign-in')),
        findsOneWidget,
      );
      // Next still goes on (Web keeps it enabled while ready).
      final next = t.widget<RaftButton>(
        find.byKey(const Key('setup-computer-next')),
      );
      expect(next.onPressed, isNotNull);
    });

    testWidgets('one signed-in runtime is enough: no sign-in card', (t) async {
      final (w, a) = (await t.runAsync(() => _fixture('owner')))!;
      addTearDown(w.dispose);
      _setup(
        a,
        runtimeStatus: 'ready_recommended',
        options: [
          _option('claude', available: true),
          _option('codex', available: true),
        ],
      );
      a.routes['GET /servers/s1/machines/m1/runtime-auth'] = (_) => {
        'availability': 'ok',
        'canAct': true,
        'status': {
          'runtimes': {
            'claude': {'kind': 'logged_out'},
            'codex': {'kind': 'logged_in'},
          },
        },
      };
      await _mount(t, w);
      expect(find.text('Sign in to a runtime'), findsNothing);
      expect(
        find.text('Runtimes detected: Claude Code (not signed in), Codex CLI.'),
        findsOneWidget,
      );
    });
  });

  group('W45-14-05 Limited badge, capability hint and install commands', () {
    testWidgets('rows say what a runtime lacks and copy its install line', (
      t,
    ) async {
      final copied = <String>[];
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      addTearDown(
        () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      final (w, a) = (await t.runAsync(() => _fixture('owner')))!;
      addTearDown(w.dispose);
      _setup(
        a,
        runtimeStatus: 'not_ready',
        options: [
          _option('claude'),
          _option('codex'),
          _option('cursor'),
          _option('dsh'),
          // A Computer-reported record wins over the bundled table.
          _option(
            'pi',
            capabilities: {
              'midTurnSteering': true,
              'subagents': true,
              'compactionReported': false,
              'source': 'machine',
            },
          ),
        ],
      );
      await _mount(t, w);
      expect(find.text('No usable runtime yet'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('onboarding-runtime-limited-cursor')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('onboarding-runtime-limited-claude')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('onboarding-runtime-limited-pi')),
        findsNothing,
      );
      expect(
        find.text(
          "May be harder to correct in Raft: it can't take new instructions mid-task or split work into parallel tasks.",
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          'May use more tokens in Raft than recommended runtimes for the same work.',
        ),
        findsOneWidget,
      );
      expect(find.text('DeepSeek Harness'), findsOneWidget);
      await t.ensureVisible(find.text('DeepSeek Harness'));
      await t.tap(find.text('DeepSeek Harness'));
      await _settle(t);
      await t.ensureVisible(find.text('Copy install command'));
      await t.tap(find.text('Copy install command'));
      await _settle(t);
      expect(copied, ['npm install -g @deepseek-ai/dsh']);
    });

    /// Cursor is one of the five runtimes upstream's table gained in v1.63
    /// (shared/src/runtimeInstallCommands.ts), and the only surface that can
    /// offer its line is this one: it has no runtime-auth sign-in.
    testWidgets('a Cursor row copies the installer Cursor documents', (
      t,
    ) async {
      final copied = <String>[];
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      addTearDown(
        () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      final (w, a) = (await t.runAsync(() => _fixture('owner')))!;
      addTearDown(w.dispose);
      _setup(
        a,
        runtimeStatus: 'not_ready',
        options: [_option('claude'), _option('cursor')],
      );
      await _mount(t, w);
      // Its name shares a Text.rich with the Limited badge, so it is not a
      // whole Text of its own.
      final row = find.textContaining('Cursor');
      expect(row, findsOneWidget);
      await t.ensureVisible(row);
      await t.tap(row);
      await _settle(t);
      await t.ensureVisible(find.text('Copy install command'));
      await t.tap(find.text('Copy install command'));
      await _settle(t);
      expect(copied, ['curl https://cursor.com/install -fsS | bash']);
    });
  });

  group('W45-14-06 the first agent could not start', () {
    /// Setup is done and the handoff is owed; Cindy (`cindy`) runs [runtime]
    /// on Studio Mac and her row says how her start went.
    Future<(WorkspaceController, _Adapter)> handoff(
      WidgetTester t, {
      required String runtime,
      required Map<String, dynamic> start,
      Map<String, dynamic> auth = const {},
      Completer<void>? holdHandoff,
      Size size = const Size(1280, 1000),
    }) async {
      final (w, a) = (await t.runAsync(() => _fixture('owner')))!;
      addTearDown(w.dispose);
      w.server = RaftRecord({
        ...w.server!.json,
        'officialOnboardingAgentId': 'cindy',
      });
      var pending = true;
      Map<String, dynamic> projection() => {
        'phase': 'complete',
        'surface': 'complete',
        'blocksChat': false,
        'postSetup': {'surveyPending': false, 'handoffPending': pending},
      };
      a.routes['GET /servers/s1/setup-projection'] = (_) => projection();
      a.routes['POST /servers/s1/setup-handoff'] = (_) async {
        await holdHandoff?.future;
        pending = false;
        return projection();
      };
      a.routes['GET /agents'] = (_) => [
        {
          'id': 'cindy',
          'name': 'Cindy',
          'runtime': runtime,
          'machineId': 'm1',
          'status': 'inactive',
          ...start,
        },
      ];
      a.routes['GET /servers/s1/machines'] = (_) => {
        'machines': [
          {'id': 'm1', 'name': 'Studio Mac', 'status': 'online'},
        ],
      };
      a.routes['GET /servers/s1/machines/m1/runtime-auth'] = (_) => {
        'availability': 'ok',
        'canAct': true,
        'status': {'runtimes': auth},
      };
      a.routes['POST /agents/cindy/start'] = (_) => {'ok': true};
      await t.runAsync(
        () => Future.wait([
          w.services.entityDirectory.refresh(WorkspaceEntityKind.agents),
          w.services.entityDirectory.refresh(WorkspaceEntityKind.computers),
        ]),
      );
      return (await _mount(t, w, size: size), a);
    }

    testWidgets('a signed-out runtime makes Sign in the next step', (t) async {
      await handoff(
        t,
        runtime: 'claude',
        start: {
          'activity': 'offline',
          'lastRuntimeError': {'spawnFailureReason': 'runtime_login_required'},
        },
        auth: {
          'claude': {'kind': 'logged_out'},
        },
      );
      expect(find.text('One more step'), findsOneWidget);
      expect(find.text('Cindy takes it from here'), findsNothing);
      expect(find.text("Cindy couldn't start"), findsOneWidget);
      expect(
        find.textContaining(
          "Claude Code isn't signed in on Studio Mac. Sign in, and Cindy will start.",
          findRichText: true,
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('first-agent-failed-switch-runtime')),
        findsOneWidget,
      );
      expect(find.text('Sign in to Claude Code'), findsOneWidget);
      expect(find.text('Skip for now'), findsOneWidget);
      expect(find.text("Let's go"), findsNothing);
    });

    testWidgets('another failure offers Switch runtime, which finishes setup '
        'and opens her profile', (t) async {
      final (w, _) = await handoff(
        t,
        runtime: 'codex',
        start: {
          'activity': 'offline',
          'activityDetailKind': 'runtime_unavailable',
          'lastRuntimeError': {'spawnFailureReason': 'model_unsupported'},
        },
        auth: {
          'codex': {'kind': 'logged_in'},
        },
      );
      expect(
        find.text(
          "Codex CLI on Studio Mac didn't start. Switch Cindy to another runtime, or restart Raft Computer there.",
        ),
        findsOneWidget,
      );
      expect(find.text('Sign in to Codex CLI'), findsNothing);
      await t.tap(find.text('Switch runtime'));
      await _settle(t);
      expect(find.text('Conversation'), findsOneWidget);
      expect(w.location.profile?.kind, RaftProfileKind.agent);
      expect(w.location.profile?.id, 'cindy');
    });

    testWidgets('an agent that is running keeps Let\'s go', (t) async {
      await handoff(t, runtime: 'claude', start: {'status': 'active'});
      expect(find.text('Cindy takes it from here'), findsOneWidget);
      expect(find.text("Let's go"), findsOneWidget);
      expect(find.text("Cindy couldn't start"), findsNothing);
    });

    testWidgets('Switch runtime does not open her profile on another server '
        'the owner moved to meanwhile', (t) async {
      final held = Completer<void>();
      final (w, a) = await handoff(
        t,
        runtime: 'codex',
        start: {
          'activity': 'offline',
          'activityDetailKind': 'runtime_unavailable',
          'lastRuntimeError': {'spawnFailureReason': 'model_unsupported'},
        },
        holdHandoff: held,
      );
      _setup(a, server: 's2', machine: 'm2', runtimeStatus: 'unknown');
      await t.tap(find.text('Switch runtime'));
      await _settle(t);
      await _switchTo(t, w, 's2');
      held.complete();
      await _settle(t);
      expect(w.server?.id, 's2');
      expect(w.location.profile, isNull);
    });

    testWidgets('closing Sign in after moving to another server reads and '
        'starts nothing for the old one', (t) async {
      final (w, a) = await handoff(
        t,
        runtime: 'claude',
        start: {
          'activity': 'offline',
          'lastRuntimeError': {'spawnFailureReason': 'runtime_login_required'},
        },
        auth: {
          'claude': {'kind': 'logged_out'},
        },
      );
      _setup(a, server: 's2', machine: 'm2', runtimeStatus: 'unknown');
      await t.tap(find.byKey(const Key('first-agent-failed-sign-in')));
      await _settle(t);
      final dialog = find.byType(ComputerRuntimeSignInView);
      expect(dialog, findsOneWidget);
      await _switchTo(t, w, 's2');
      // The runtime got signed in on s1's Computer meanwhile.
      a.routes['GET /servers/s1/machines/m1/runtime-auth'] = (_) => {
        'availability': 'ok',
        'canAct': true,
        'status': {
          'runtimes': {
            'claude': {'kind': 'logged_in'},
          },
        },
      };
      final mark = a.calls.length;
      Navigator.of(t.element(dialog)).pop();
      await _settle(t);
      expect(
        _callsTo(a, 'GET', '/servers/s1/machines/m1/runtime-auth', mark: mark),
        0,
      );
      expect(_callsTo(a, 'POST', '/agents/cindy/start', mark: mark), 0);
    });

    // At 1.0x in the test font (every glyph a full em, wider than any real
    // locale): the footer stacks below Web's md (768), and from there its
    // row wraps instead of overflowing.
    for (final width in const [360.0, 390.0, 640.0, 768.0, 1024.0]) {
      for (final (runtime, start) in [
        ('claude', {'spawnFailureReason': 'runtime_login_required'}),
        ('codex', {'spawnFailureReason': 'model_unsupported'}),
      ]) {
        testWidgets('the failed-start handoff fits at ${width.toInt()} '
            '($runtime)', (t) async {
          await handoff(
            t,
            runtime: runtime,
            start: {
              'activity': 'offline',
              'activityDetailKind': 'runtime_unavailable',
              'lastRuntimeError': start,
            },
            // Codex is signed in: its next step is another runtime.
            auth: {
              runtime: {
                'kind': runtime == 'claude' ? 'logged_out' : 'logged_in',
              },
            },
            size: Size(width, 844),
          );
          expect(find.text('One more step'), findsOneWidget);
          expect(t.takeException(), isNull);
          final skip = t.getRect(find.text('Skip for now'));
          final primary = t.getRect(
            find.text(
              runtime == 'claude' ? 'Sign in to Claude Code' : 'Switch runtime',
            ),
          );
          // ServerSetupHandoffStep: `flex-col-reverse md:flex-row`. Below
          // md the pink action is on top; from md it comes last (beside
          // Skip for now, or under it when the row is too narrow).
          if (width < 768) {
            expect(primary.bottom, lessThan(skip.top));
          } else {
            expect(primary.top, greaterThanOrEqualTo(skip.top));
          }
        });
      }
    }

    testWidgets('after Skip for now nothing watches her Computer any more', (
      t,
    ) async {
      final (w, a) = await handoff(
        t,
        runtime: 'claude',
        start: {
          'activity': 'offline',
          'lastRuntimeError': {'spawnFailureReason': 'runtime_login_required'},
        },
        auth: {
          'claude': {'kind': 'logged_out'},
        },
      );
      expect(
        _callsTo(a, 'GET', '/servers/s1/machines/m1/runtime-auth'),
        greaterThan(0),
      );
      await t.tap(find.text('Skip for now'));
      await _settle(t);
      expect(find.text('Conversation'), findsOneWidget);
      var gateBuilds = 0;
      final previous = debugOnRebuildDirtyWidget;
      debugOnRebuildDirtyWidget = (element, _) {
        if (element.widget is ServerSetupGate) gateBuilds++;
      };
      addTearDown(() => debugOnRebuildDirtyWidget = previous);
      final mark = a.calls.length;
      runtimeAuthClientOf(w).invalidate('s1', 'm1');
      // An activity patch on her row.
      a.routes['GET /agents'] = (_) => [
        {
          'id': 'cindy',
          'name': 'Cindy',
          'runtime': 'claude',
          'machineId': 'm1',
          'status': 'active',
          'activity': 'working',
        },
      ];
      await t.runAsync(
        () => w.services.entityDirectory.refresh(WorkspaceEntityKind.agents),
      );
      await _settle(t);
      expect(
        _callsTo(a, 'GET', '/servers/s1/machines/m1/runtime-auth', mark: mark),
        0,
      );
      expect(gateBuilds, 0);
    });
  });

  group('PR #796 review: the computer step after a switch', () {
    testWidgets('a refused Check again on one server does not follow the '
        'owner to another', (t) async {
      final (w, a) = (await t.runAsync(() => _fixture('owner')))!;
      addTearDown(w.dispose);
      _setup(a, runtimeStatus: 'unknown');
      _setup(
        a,
        server: 's2',
        machine: 'm2',
        machineName: 'Lab PC',
        runtimeStatus: 'unknown',
      );
      a.routes['POST /servers/s1/machines/m1/runtimes/rescan'] = (_) => {
        'error': 'Forbidden',
      };
      a.statuses['POST /servers/s1/machines/m1/runtimes/rescan'] = 403;
      await _mount(t, w);
      await t.pump(const Duration(seconds: 15));
      await t.tap(_checkAgain);
      await _settle(t);
      expect(_checkAgain, findsNothing);
      await _switchTo(t, w, 's2');
      // s2's owner gets s2's own wait and its own Check again.
      expect(_hint, findsNothing);
      expect(
        find.textContaining(_notAllowed, findRichText: true),
        findsNothing,
      );
      await t.pump(const Duration(seconds: 15));
      expect(_hint, findsOneWidget);
      expect(_checkAgain, findsOneWidget);
      expect(
        find.textContaining(_notAllowed, findRichText: true),
        findsNothing,
      );
    });

    testWidgets('leaving the step for chat stops reading its Computer', (
      t,
    ) async {
      final (w, a) = (await t.runAsync(() => _fixture('owner')))!;
      addTearDown(w.dispose);
      _setup(
        a,
        runtimeStatus: 'ready_recommended',
        options: [_option('claude', available: true)],
      );
      a.routes['GET /servers/s1/machines/m1/runtime-auth'] = (_) => {
        'availability': 'ok',
        'canAct': true,
        'status': {
          'runtimes': {
            'claude': {'kind': 'logged_in'},
          },
        },
      };
      await _mount(t, w);
      expect(
        _callsTo(a, 'GET', '/servers/s1/machines/m1/runtime-auth'),
        greaterThan(0),
      );
      a.routes['GET /servers/s1/setup-projection'] = (_) => {
        'phase': 'complete',
        'surface': 'complete',
        'blocksChat': false,
        'postSetup': {'surveyPending': false, 'handoffPending': false},
      };
      await t.tap(find.byKey(const Key('setup-computer-next')));
      await _settle(t);
      expect(find.text('Conversation'), findsOneWidget);
      final mark = a.calls.length;
      runtimeAuthClientOf(w).invalidate('s1', 'm1');
      await _settle(t);
      expect(
        _callsTo(a, 'GET', '/servers/s1/machines/m1/runtime-auth', mark: mark),
        0,
      );
    });

    testWidgets('an owner whose machine list failed is not told to ask '
        'someone else', (t) async {
      final (w, a) = (await t.runAsync(() => _fixture('owner')))!;
      addTearDown(w.dispose);
      _setup(a, runtimeStatus: 'unknown');
      // The projection says a Computer is online; the list did not load.
      a.statuses['GET /servers/s1/machines'] = 500;
      await _mount(t, w);
      await t.pump(const Duration(seconds: 15));
      expect(_hint, findsOneWidget);
      expect(
        find.textContaining(_notAllowed, findRichText: true),
        findsNothing,
      );
    });
  });

  group('PR #796 review: signed-out rows at 1.0x', () {
    for (final width in const [360.0, 390.0]) {
      testWidgets('signed-out runtime rows fit at ${width.toInt()}', (t) async {
        final (w, a) = (await t.runAsync(() => _fixture('owner')))!;
        addTearDown(w.dispose);
        _setup(
          a,
          runtimeStatus: 'ready_recommended',
          options: [
            _option('claude', available: true),
            _option('codex', available: true),
          ],
        );
        a.routes['GET /servers/s1/machines/m1/runtime-auth'] = (_) => {
          'availability': 'ok',
          'canAct': true,
          'status': {
            'runtimes': {
              'claude': {'kind': 'logged_out'},
              'codex': {'kind': 'logged_out'},
            },
          },
        };
        await _mount(t, w, size: Size(width, 844));
        expect(find.text('Detected · not signed in'), findsNWidgets(2));
        expect(t.takeException(), isNull);
      });
    }
  });
}
