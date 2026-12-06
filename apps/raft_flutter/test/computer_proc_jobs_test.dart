// W45-07-04 (Web 1.45 useMachineProcJobs.ts, MachineAgentProcJobs.tsx,
// procJobsCopy.ts, MachineAgentList.tsx stopProcJob): each agent's
// `raft proc` jobs on the Computer page, read while the Computer is online,
// and Stop after a confirmation for whoever controls the Computer.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/raft_location.dart';
import 'package:raft_flutter/features/computer_proc_jobs.dart';

import 'mobile_computer_navigation_test.dart' show computer, fixture;

const _builder = <String, dynamic>{
  'id': '11111111-1111-4111-8111-111111111111',
  'name': 'builder',
  'displayName': 'Builder Bot',
  'status': 'active',
  'runtime': 'codex',
  'machineId': 'computer-a',
  'activity': 'online',
};

const _quiet = <String, dynamic>{
  'id': '22222222-2222-4222-8222-222222222222',
  'name': 'quiet',
  'displayName': 'Quiet Bot',
  'status': 'active',
  'runtime': 'codex',
  'machineId': 'computer-a',
  'activity': 'online',
};

const _jobsPath = '/servers/a/machines/computer-a/proc-jobs';

class _Jobs {
  _Jobs({
    Map<String, dynamic> machine = computer,
    String role = 'owner',
    this.principal = 'alice',
  }) {
    f.servers[0]['role'] = role;
    f.overrides['GET /agents'] = (_) => [_builder, _quiet];
    f.overrides['GET /servers/a/machines'] = (_) => {
      'machines': [
        machine,
        {...machine, 'id': 'computer-b', 'name': 'Second Computer'},
      ],
      'latestComputerVersion': '1.0.44',
    };
    f.overrides['GET $_jobsPath'] = (_) => answer;
    f.overrides['GET /servers/a/machines/computer-b/proc-jobs'] = (_) => {
      'status': 'known',
      'jobs': const [],
    };
    f.overrides['POST $_jobsPath/stop'] = (o) {
      stops.add(Map<String, dynamic>.from(o.data as Map));
      final refusal = stopRefusal;
      if (refusal != null) {
        f.adapter.statuses['POST $_jobsPath/stop'] = 409;
        return {'error': 'refused', 'code': refusal};
      }
      f.adapter.statuses.remove('POST $_jobsPath/stop');
      return {'outcome': stopOutcome};
    };
  }

  final f = fixture();
  final String principal;
  final stops = <Map<String, dynamic>>[];
  String stopOutcome = 'stopped';
  String? stopRefusal;
  late DateTime now = DateTime.now().toUtc();
  late Map<String, dynamic> answer = {
    'status': 'known',
    'reportedAt': now.toIso8601String(),
    'jobs': [
      {
        'agentId': _builder['id'],
        'name': 'old-build',
        'state': 'exited',
        'startedAt': now.subtract(const Duration(hours: 5)).toIso8601String(),
        'exitedAt': now.subtract(const Duration(hours: 1)).toIso8601String(),
        'exitCode': 1,
      },
      {
        'agentId': _builder['id'],
        'name': 'dev-server',
        'state': 'running',
        'startedAt': now
            .subtract(const Duration(hours: 3, minutes: 5))
            .toIso8601String(),
        'rssBytes': 300 * 1024 * 1024,
        'memoryMaxBytes': 4 * 1024 * 1024 * 1024,
      },
      {
        'agentId': _builder['id'],
        'name': 'watcher',
        'state': 'running',
        'startedAt': now
            .subtract(const Duration(seconds: 45))
            .toIso8601String(),
      },
    ],
  };

  /// Every Stop sent, to any Computer.
  List<String> get stopsSent => [
    for (final c in f.adapter.calls)
      if (c.method == 'POST' && c.path.endsWith('/proc-jobs/stop')) c.path,
  ];

  /// The page moves to [uri] (another Computer, or the Computers list).
  Future<void> go(WidgetTester t, String uri) async {
    f.workspace(t).navigation.navigate(RaftLocation.parse(uri));
    f.workspace(t).notifyListeners();
    await f.flush(t);
    // The phone's page transition (450 ms) ends; the page it left goes.
    await t.pump(const Duration(seconds: 1));
    await f.flush(t);
  }

  Future<void> openStop(WidgetTester t, String name) async {
    await see(t, stop(name));
    await t.tap(stop(name));
    await f.flush(t);
    expect(dialog, findsOneWidget);
  }

  /// A Stop dialog that is still open is confirmed: whatever it sends shows
  /// in [stopsSent].
  Future<void> confirmIfOpen(WidgetTester t) async {
    if (dialog.evaluate().isEmpty) return;
    await t.tap(find.byKey(const ValueKey('proc-job-stop-confirm')));
    await f.flush(t);
  }

  int get reads => f.adapter.calls
      .where((c) => c.path == _jobsPath && c.method == 'GET')
      .length;

  Future<void> open(WidgetTester t, {double width = 390}) async {
    await f.mount(
      t,
      'light',
      width,
      principal: principal,
      uri: Uri.parse('/s/alpha/computer/computer-a'),
    );
    addTearDown(() => f.close(t));
    await f.flush(t);
  }

  Finder get jobs =>
      find.byKey(ValueKey('machine-agent-proc-jobs-${_builder['id']}'));
  Finder line(String name) => find.byKey(ValueKey('proc-job-$name'));
  Finder stop(String name) => find.byKey(ValueKey('proc-job-stop-$name'));
  Finder get dialog => find.byKey(const ValueKey('proc-job-stop-dialog'));

  String lineText(WidgetTester t, String name) => [
    for (final e
        in find
            .descendant(of: line(name), matching: find.byType(Text))
            .evaluate())
      (e.widget as Text).data ?? '',
  ].join(' | ');

  Future<void> see(WidgetTester t, Finder target) async {
    await t.ensureVisible(target);
    await t.pump();
  }
}

void main() {
  testWidgets('lists each agent\'s jobs under its row, running first then '
      'newest, with how long it ran or how it ended and its memory', (t) async {
    final h = _Jobs();
    await h.open(t);
    await h.see(t, h.jobs);
    expect(h.reads, 1);
    expect(
      find.descendant(of: h.jobs, matching: find.text('Jobs')),
      findsOneWidget,
    );
    final order = [
      for (final name in ['watcher', 'dev-server', 'old-build'])
        t.getTopLeft(h.line(name)).dy,
    ];
    expect(order, [...order]..sort());
    // Started 45 s before the page opened; a slow machine adds a second.
    expect(h.lineText(t, 'watcher'), matches(RegExp(r'Running 4[5-9]s')));
    expect(h.lineText(t, 'dev-server'), contains('Running 3h 5m'));
    expect(h.lineText(t, 'dev-server'), contains('300.0 MB of 4.0 GB'));
    expect(h.lineText(t, 'old-build'), contains('Exited with code 1 · 1h ago'));
    // The agent with no jobs gets no line; Stop only on running jobs.
    expect(
      find.byKey(ValueKey('machine-agent-proc-jobs-${_quiet['id']}')),
      findsNothing,
    );
    expect(h.stop('dev-server'), findsOneWidget);
    expect(h.stop('old-build'), findsNothing);
  });

  testWidgets('an unknown answer shows no line (never "no jobs")', (t) async {
    final h = _Jobs()..answer = {'status': 'unknown'};
    await h.open(t);
    expect(h.reads, 1);
    expect(h.jobs, findsNothing);
    expect(find.text('Jobs'), findsNothing);
  });

  testWidgets('an offline Computer is not asked', (t) async {
    final h = _Jobs(machine: {...computer, 'status': 'offline'});
    await h.open(t);
    expect(h.reads, 0);
    expect(h.jobs, findsNothing);
  });

  testWidgets('reads again every 30 s while shown', (t) async {
    final h = _Jobs();
    await h.open(t);
    expect(h.reads, 1);
    await t.pump(const Duration(seconds: 30));
    await h.f.flush(t);
    expect(h.reads, 2);
  });

  testWidgets('Stop asks first; Cancel sends nothing; confirming stops the '
      'job, shows it ended at once and reads again', (t) async {
    final h = _Jobs();
    await h.open(t);
    await h.see(t, h.stop('dev-server'));
    await t.tap(h.stop('dev-server'));
    await h.f.flush(t);
    expect(h.dialog, findsOneWidget);
    expect(find.text('Stop dev-server?'), findsOneWidget);
    await t.tap(find.descendant(of: h.dialog, matching: find.text('Cancel')));
    await h.f.flush(t);
    expect(h.dialog, findsNothing);
    expect(h.stops, isEmpty);

    await t.tap(h.stop('dev-server'));
    await h.f.flush(t);
    await t.tap(find.byKey(const ValueKey('proc-job-stop-confirm')));
    await h.f.flush(t);
    expect(h.dialog, findsNothing);
    expect(h.stops, [
      {'agentId': _builder['id'], 'name': 'dev-server'},
    ]);
    // The report still says running: the confirmed Stop shows it ended.
    expect(h.lineText(t, 'dev-server'), contains('Stopped by a person'));
    expect(h.stop('dev-server'), findsNothing);
    final afterStop = h.reads;
    expect(afterStop, 2);
    await t.pump(const Duration(seconds: 3));
    await h.f.flush(t);
    expect(h.reads, afterStop + 1);
  });

  testWidgets('a Computer that needs an update says so; a job that already '
      'ended says so', (t) async {
    final h = _Jobs()..stopRefusal = 'computer_upgrade_required';
    await h.open(t);
    await h.see(t, h.stop('watcher'));
    await t.tap(h.stop('watcher'));
    await h.f.flush(t);
    await t.tap(find.byKey(const ValueKey('proc-job-stop-confirm')));
    await h.f.flush(t);
    expect(
      find.text('Update this Computer to stop its jobs from here.'),
      findsOneWidget,
    );
    expect(h.lineText(t, 'watcher'), contains('Running'));

    h
      ..stopRefusal = null
      ..stopOutcome = 'already_exited';
    await t.pump(const Duration(seconds: 5));
    await t.tap(h.stop('watcher'));
    await h.f.flush(t);
    await t.tap(find.byKey(const ValueKey('proc-job-stop-confirm')));
    await h.f.flush(t);
    expect(find.text('watcher had already ended.'), findsOneWidget);
  });

  testWidgets('a member who does not control the Computer sees the jobs '
      'without Stop', (t) async {
    final h = _Jobs(role: 'member', principal: 'bob');
    await h.open(t);
    await h.see(t, h.jobs);
    expect(h.line('dev-server'), findsOneWidget);
    expect(h.stop('dev-server'), findsNothing);
  });

  for (final width in [390.0, 1280.0]) {
    testWidgets('at $width Stop closes when the page shows another Computer, '
        'and nothing is stopped', (t) async {
      final h = _Jobs();
      await h.open(t, width: width);
      await h.openStop(t, 'dev-server');
      await h.go(t, '/s/alpha/computer/computer-b');
      await h.confirmIfOpen(t);
      expect(h.stopsSent, isEmpty);
      expect(h.dialog, findsNothing);
    });

    testWidgets('at $width Stop closes when the Computer page goes away, and '
        'nothing is stopped', (t) async {
      final h = _Jobs();
      await h.open(t, width: width);
      await h.openStop(t, 'dev-server');
      await h.go(t, '/s/alpha/computers');
      await h.confirmIfOpen(t);
      expect(h.stopsSent, isEmpty);
      expect(h.dialog, findsNothing);
    });
  }

  testWidgets('Stop closes when the Computer goes offline, and nothing is '
      'stopped', (t) async {
    final h = _Jobs();
    await h.open(t, width: 1280);
    await h.openStop(t, 'dev-server');
    h.f.workspace(t).services.entityDirectory.computerPatchReceiver()(
      'computer-a',
      {'status': 'offline'},
    );
    await h.f.flush(t);
    await h.confirmIfOpen(t);
    expect(h.stopsSent, isEmpty);
    expect(h.dialog, findsNothing);
  });

  testWidgets('a Stop answered after the page moved to another Computer says '
      'nothing there', (t) async {
    final h = _Jobs()..stopOutcome = 'already_exited';
    final held = Completer<dynamic>();
    h.f.holds['POST $_jobsPath/stop'] = held;
    await h.open(t, width: 1280);
    await h.openStop(t, 'dev-server');
    await t.tap(find.byKey(const ValueKey('proc-job-stop-confirm')));
    await h.f.flush(t);
    expect(h.stopsSent, ['$_jobsPath/stop']);
    await h.go(t, '/s/alpha/computer/computer-b');
    held.complete(null);
    await h.f.flush(t);
    expect(find.text('dev-server had already ended.'), findsNothing);
  });

  testWidgets('a page with no server id reads nothing', (t) async {
    final h = _Jobs();
    await h.open(t);
    final before = h.f.adapter.calls.length;
    final jobs = ComputerProcJobs(h.f.workspace(t));
    jobs.watch(
      serverId: '',
      machineId: 'computer-a',
      online: true,
      canStop: true,
    );
    await h.f.flush(t);
    expect([
      for (final c in h.f.adapter.calls.skip(before))
        if (c.path.contains('/servers//')) c.path,
    ], isEmpty);
    jobs.dispose();
  });

  for (final scale in [1.0, 3.1]) {
    testWidgets('the jobs and the Stop dialog fit a 360x800 phone at text '
        'scale $scale', (t) async {
      final h = _Jobs();
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await h.open(t, width: 360);
      t.view.physicalSize = const Size(360, 800);
      await h.f.flush(t);
      await h.see(t, h.stop('dev-server'));
      expect(t.takeException(), isNull);
      expect(t.getRect(h.jobs).right, lessThanOrEqualTo(360));
      await t.tap(h.stop('dev-server'));
      await h.f.flush(t);
      expect(h.dialog, findsOneWidget);
      expect(t.takeException(), isNull);
      await t.tap(find.descendant(of: h.dialog, matching: find.text('Cancel')));
      await h.f.flush(t);
    });
  }
}
