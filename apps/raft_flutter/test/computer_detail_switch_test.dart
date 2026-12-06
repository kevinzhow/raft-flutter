// The Computer page's panel kept in place while the Computer, the role or
// the mount changes under it (a host that swaps the machine without a new
// panel): what a Computer's dialog or button started must never act on, or
// show its state on, another Computer, and must not survive the page.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/computer_detail_view.dart';
import 'package:raft_flutter/features/computer_handover.dart';
import 'package:raft_flutter/features/computer_proc_jobs.dart';
import 'package:raft_flutter/features/management_support.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _computer(String id) => {
  'id': id,
  'name': 'Computer $id',
  'isComputer': true,
  'status': 'online',
  'computerVersion': '1.0.44',
  'userId': 'alice',
  'runtimes': ['codex'],
  'creator': {'id': 'erin', 'name': 'erin', 'displayName': 'Erin Ops'},
  'ownerUserId': null,
  'owner': null,
  'workerRuntimesTurnedOn': <String>[],
  'canChangeWorkerRuntimes': true,
  'workerRuntimesChangeBy': 'any_member',
  'computerAttachedByCurrentUser': true,
};

final _a = _computer('computer-a'), _b = _computer('computer-b');

class _Client extends RaftClient {
  _Client()
    : super(
        origin: 'https://fixture.invalid',
        sessionStore: MemorySessionStore(),
      ) {
    user = RaftRecord({'id': 'alice'});
    selectServer('s');
  }

  final calls = <(String, String, dynamic)>[];
  final stream = StreamController<RaftEvent>.broadcast(sync: true);
  bool canDesignate = true;

  /// Held writes by path: the answer waits until the test completes it.
  final holds = <String, Completer<void>>{};

  @override
  Stream<RaftEvent> get events => stream.stream;
  @override
  void connect() {}
  @override
  Future<dynamic> request(
    String method,
    String path, {
    dynamic data,
    Map<String, dynamic>? query,
    bool authorized = true,
    bool retried = false,
    UploadCancellation? cancellation,
    void Function(int, int)? onSendProgress,
    Map<String, dynamic>? headers,
    bool acceptServerExit = false,
    Duration? receiveTimeout,
  }) async {
    calls.add((method, path, data));
    await holds['$method $path']?.future;
    if (path == '/agents') {
      return [
        for (final m in ['a', 'b'])
          {
            'id': '$m-agent',
            'name': '$m-agent',
            'displayName': 'Agent $m',
            'machineId': 'computer-$m',
            'runtime': 'codex',
            'status': 'active',
            'activity': 'online',
          },
      ];
    }
    if (path == '/servers/s/members') {
      return [
        for (final (id, name, role) in [
          ('alice', 'Alice', 'owner'),
          ('dave', 'Dave Dev', 'admin'),
          ('erin', 'Erin Ops', 'owner'),
        ])
          {'userId': id, 'name': id, 'displayName': name, 'role': role},
      ];
    }
    if (path == '/feature-flags/evaluate') {
      return {
        'evaluations': [
          {'key': 'worker_v1', 'enabled': true},
        ],
      };
    }
    if (method == 'GET' && path.endsWith('/handover')) {
      return {
        'handover': null,
        'canDesignate': canDesignate,
        'canCancel': false,
        'upgradeRequired': false,
      };
    }
    if (method == 'GET' && path.endsWith('/proc-jobs')) {
      final m = path.contains('computer-a') ? 'a' : 'b';
      return {
        'status': 'known',
        'jobs': [
          {
            'agentId': '$m-agent',
            'name': 'dev-server',
            'state': 'running',
            'startedAt': DateTime.now().toUtc().toIso8601String(),
          },
        ],
      };
    }
    if (path.endsWith('/proc-jobs/stop')) return {'outcome': 'already_exited'};
    return <String, dynamic>{};
  }

  /// Every write the page sent (handover, Stop, owner).
  List<String> get writes => [
    for (final (method, path, data) in calls)
      if (method != 'GET' &&
          (path.endsWith('/handover') ||
              path.endsWith('/proc-jobs/stop') ||
              path.endsWith('/owner')))
        '$method $path ${data ?? ''}'.trim(),
  ];

  int reads(String suffix) =>
      calls.where((c) => c.$1 == 'GET' && c.$2.endsWith(suffix)).length;
}

void main() {
  late _Client client;
  late WorkspaceController w;
  late ValueNotifier<Map<String, dynamic>?> shown;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    client = _Client();
    w = WorkspaceController(client)
      ..server = RaftRecord({'id': 's', 'slug': 'studio', 'role': 'owner'});
    rememberServerFlag(w, 'worker_v1', true, pageIdentity(w));
    shown = ValueNotifier(_a);
  });
  tearDown(() async {
    shown.dispose();
    w.dispose();
    await client.stream.close();
    await client.dispose();
  });

  /// Answers arrive and routes finish moving (bounded: a loading button
  /// spins for as long as its request is held).
  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 4; i++) {
      await t.runAsync(() => Future<void>.delayed(Duration.zero));
      await t.pump(const Duration(milliseconds: 50));
    }
    await t.pump(const Duration(milliseconds: 500));
    await t.pump();
  }

  Future<void> page(WidgetTester t) async {
    t.view.physicalSize = const Size(1100, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    addTearDown(() async {
      await t.pumpWidget(const SizedBox.shrink());
      await settle(t);
    });
    await t.pumpWidget(
      MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: raftTheme(),
        home: Scaffold(
          body: ValueListenableBuilder<Map<String, dynamic>?>(
            valueListenable: shown,
            builder: (_, machine, _) => machine == null
                ? const SizedBox.shrink()
                : ComputerDetailPanel(controller: w, machine: machine),
          ),
        ),
      ),
    );
    await settle(t);
  }

  Future<void> press(WidgetTester t, Finder target) async {
    await t.ensureVisible(target);
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(target);
    await settle(t);
  }

  final handOver = find.byKey(const ValueKey('computer-hand-over'));
  final handOverDialog = find.byKey(
    const ValueKey('hand-over-computer-dialog'),
  );
  final stopDialog = find.byKey(const ValueKey('proc-job-stop-dialog'));
  final makeMine = find.byKey(
    const ValueKey('computer-worker-runtimes-make-mine'),
  );

  Future<void> openHandOver(WidgetTester t) async {
    await press(t, handOver);
    expect(handOverDialog, findsOneWidget);
    await t.tap(
      find.descendant(
        of: handOverDialog,
        matching: find.byKey(const ValueKey('hand-over-person')),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Dave Dev').last);
    await t.pumpAndSettle();
  }

  /// A dialog still open is confirmed: what it sends shows in the writes.
  Future<void> confirmIfOpen(WidgetTester t) async {
    if (handOverDialog.evaluate().isNotEmpty) {
      await t.tap(
        find.descendant(
          of: handOverDialog,
          matching: find.widgetWithText(RaftButton, 'Hand over'),
        ),
      );
      await settle(t);
    }
    if (stopDialog.evaluate().isNotEmpty) {
      await t.tap(find.byKey(const ValueKey('proc-job-stop-confirm')));
      await settle(t);
    }
  }

  final changes = <String, void Function()>{
    'another Computer is shown': () => shown.value = _b,
    'the page goes away': () => shown.value = null,
  };

  for (final MapEntry(key: change, value: apply) in changes.entries) {
    testWidgets('Hand over: $change closes the dialog and nothing is sent', (
      t,
    ) async {
      await page(t);
      await openHandOver(t);
      apply();
      await settle(t);
      await confirmIfOpen(t);
      expect(client.writes, isEmpty);
      expect(handOverDialog, findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('Stop: $change closes the dialog and nothing is sent', (
      t,
    ) async {
      await page(t);
      await press(t, find.byKey(const ValueKey('proc-job-stop-dev-server')));
      expect(stopDialog, findsOneWidget);
      apply();
      await settle(t);
      await confirmIfOpen(t);
      expect(client.writes, isEmpty);
      expect(stopDialog, findsNothing);
      expect(t.takeException(), isNull);
    });
  }

  // The role drops while a dialog is open: the dialog closes at the end of
  // the next frame, and a press that lands before then sends nothing.
  testWidgets('Hand over pressed before its dialog closes on a role change '
      'sends nothing', (t) async {
    await page(t);
    await openHandOver(t);
    w.server = RaftRecord({'id': 's', 'slug': 'studio', 'role': 'member'});
    w.notifyListeners();
    await t.tap(
      find.descendant(
        of: handOverDialog,
        matching: find.widgetWithText(RaftButton, 'Hand over'),
      ),
    );
    await settle(t);
    expect(client.writes, isEmpty);
    expect(handOverDialog, findsNothing);
  });

  testWidgets('Stop confirmed before its dialog closes on a role change '
      'sends nothing', (t) async {
    await page(t);
    await press(t, find.byKey(const ValueKey('proc-job-stop-dev-server')));
    w.server = RaftRecord({'id': 's', 'slug': 'studio', 'role': 'member'});
    w.notifyListeners();
    await t.tap(find.byKey(const ValueKey('proc-job-stop-confirm')));
    await settle(t);
    expect(client.writes, isEmpty);
    expect(stopDialog, findsNothing);
  });

  testWidgets('Stop: the Computer going offline closes the dialog and '
      'nothing is sent', (t) async {
    await page(t);
    await press(t, find.byKey(const ValueKey('proc-job-stop-dev-server')));
    shown.value = {..._a, 'status': 'offline'};
    await settle(t);
    await confirmIfOpen(t);
    expect(client.writes, isEmpty);
    expect(stopDialog, findsNothing);
  });

  testWidgets('a role that drops to member reads the handover again: Hand '
      'over goes and its dialog closes', (t) async {
    await page(t);
    expect(client.reads('/handover'), 1);
    await press(t, handOver);
    expect(handOverDialog, findsOneWidget);
    client.canDesignate = false;
    w.server = RaftRecord({'id': 's', 'slug': 'studio', 'role': 'member'});
    w.notifyListeners();
    await settle(t);
    expect(client.reads('/handover'), 2);
    expect(handOver, findsNothing);
    expect(handOverDialog, findsNothing);
    expect(client.writes, isEmpty);
  });

  testWidgets('Make it mine in flight on one Computer leaves the next '
      'Computer\'s button free', (t) async {
    final held = client.holds['PUT /servers/s/machines/computer-a/owner'] =
        Completer<void>();
    await page(t);
    await press(t, makeMine);
    expect(t.widget<RaftButton>(makeMine).loading, isTrue);
    shown.value = _b;
    await settle(t);
    expect(t.widget<RaftButton>(makeMine).loading, isFalse);
    expect(t.widget<RaftButton>(makeMine).onPressed, isNotNull);

    final heldB = client.holds['PUT /servers/s/machines/computer-b/owner'] =
        Completer<void>();
    await press(t, makeMine);
    expect(t.widget<RaftButton>(makeMine).loading, isTrue);
    // Computer A's request ends late: B's stays loading until its own does.
    held.complete();
    await settle(t);
    expect(t.widget<RaftButton>(makeMine).loading, isTrue);
    heldB.complete();
    await settle(t);
    expect(t.widget<RaftButton>(makeMine).loading, isFalse);
  });

  testWidgets('another Computer on the same server and session keeps the '
      'worker_v1 answer: it is not asked again', (t) async {
    await page(t);
    final asks = client.calls
        .where((c) => c.$2 == '/feature-flags/evaluate')
        .length;
    expect(asks, 1);
    shown.value = _b;
    await settle(t);
    expect(makeMine, findsOneWidget);
    expect(
      client.calls.where((c) => c.$2 == '/feature-flags/evaluate').length,
      asks,
    );
  });

  // A route outlives the widget that pushed it until that widget removes it
  // at the end of the frame: rebuilding the open dialog after its caller is
  // gone must not look anything up through the caller's context.
  final routes = <String, Route<Object?> Function(BuildContext)>{
    'proc-job-stop-dialog': (context) => procJobStopDialogRoute(
      context,
      name: 'dev-server',
      agentName: 'Agent a',
      onStop: () async {},
    ),
    'hand-over-computer-dialog': (context) =>
        handOverComputerDialogRoute(context, w, _a, handOver: (_) async {}),
  };
  for (final MapEntry(key: key, value: route) in routes.entries) {
    testWidgets('the open $key rebuilds after its caller is gone', (t) async {
      final caller = ValueNotifier(true), dark = ValueNotifier(false);
      addTearDown(caller.dispose);
      addTearDown(dark.dispose);
      addTearDown(() => t.pumpWidget(const SizedBox.shrink()));
      await t.pumpWidget(
        ValueListenableBuilder<bool>(
          valueListenable: dark,
          builder: (_, isDark, _) => MaterialApp(
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            theme: raftTheme(dark: isDark),
            home: Scaffold(
              body: ValueListenableBuilder<bool>(
                valueListenable: caller,
                builder: (_, show, _) => show
                    ? Builder(
                        builder: (context) => TextButton(
                          key: const ValueKey('open'),
                          onPressed: () => unawaited(
                            Navigator.of(
                              context,
                              rootNavigator: true,
                            ).push(route(context)),
                          ),
                          child: const Text('open'),
                        ),
                      )
                    : const SizedBox(),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.byKey(const ValueKey('open')));
      await t.pumpAndSettle();
      expect(find.byKey(ValueKey(key)), findsOneWidget);

      caller.value = false;
      await t.pump();
      dark.value = true;
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await t.pump();
      await t.pump();
      expect(t.takeException(), isNull);
      expect(find.byKey(ValueKey(key)), findsOneWidget);
    });
  }
}
