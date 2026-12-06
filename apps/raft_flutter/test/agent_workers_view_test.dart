// Web 1.45 Worker v1 Workers view of an agent's Activity tab
// (components/agent/agentWorkers.ts, AgentWorkerRows.tsx,
// AgentWorkerTimeline.tsx, AgentActivityLog.tsx `WorkersList`; server
// routes/agents.ts `GET /agents/:id/workers`, `/workers/recent`,
// `/workers/:launchId/timeline`, `POST /workers/:worker/stop`).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/device_preferences.dart';
import 'package:raft_flutter/data/raft_location.dart';
import 'package:raft_flutter/features/agent_detail_view.dart';
import 'package:raft_flutter/features/agent_worker_timeline.dart'
    show compactWorkerTokens;
import 'package:raft_flutter/features/agent_workers.dart';
import 'package:raft_flutter/features/conversation_worker_state.dart'
    show WorkerV1Flag;
import 'package:raft_flutter/features/worker_observability_text.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/agent_panel_fixture.dart';

String _ago(Duration d) => DateTime.now().toUtc().subtract(d).toIso8601String();

Map<String, dynamic> _row({
  String worker = 'w1',
  String? object = '#eng:#7',
  String state = 'running',
  String? launchId = 'worker-w1-abc',
  Duration since = const Duration(minutes: 12),
  bool stalled = false,
  String? doing,
  String? tool,
  int? inToolForMs,
  Duration? waiting,
  String? waitingFrom,
  List<Map<String, dynamic>>? conversations,
  Map<String, dynamic>? progress,
}) => {
  'agentId': 'a',
  'worker': worker,
  'object': ?object,
  if (object != null) 'objectKind': 'task',
  'model': 'claude-opus-5-5',
  'since': _ago(since),
  'state': state,
  'launchId': ?launchId,
  'stalled': ?(stalled ? true : null),
  'doing': ?doing,
  'tool': ?tool,
  'inToolForMs': ?inToolForMs,
  if (waiting != null) 'oldestWaitingAt': _ago(waiting),
  'waitingFrom': ?waitingFrom,
  'conversations': ?conversations,
  'progress': ?progress,
};

Map<String, dynamic> _known(
  List<Object?> rows, {
  bool stale = false,
  int ageMs = 1000,
  String digest = 'd1',
}) => {
  'status': 'known',
  'receivedAt': _ago(Duration(milliseconds: ageMs)),
  'ageMs': ageMs,
  'stale': stale,
  'digest': digest,
  'workers': rows,
};

Map<String, dynamic> _event(
  int seq,
  String kind,
  Map<String, dynamic> data, {
  Duration ago = const Duration(minutes: 5),
}) => {'seq': seq, 'kind': kind, 'data': data, 'occurredAt': _ago(ago)};

RaftApiException _refused(String code, {int status = 409}) =>
    RaftApiException.response(
      'refused',
      status: status,
      body: {'error': 'refused', 'code': code},
    );

String _plain(String source, Map<String, Object?> values) =>
    source.replaceAllMapped(RegExp(r'\{(\w+)\}'), (m) => '${values[m[1]]}');

/// The answers the panel reads; each test sets what it needs.
class _Server {
  Object? Function() workers = () => _known([_row()]);
  Object? Function() recent = () => {'workers': <Object?>[]};
  Object? Function() timeline = () => {
    'launchId': 'worker-w1-abc',
    'events': <Object?>[],
  };
  int reads = 0;

  /// More reads a test answers (a message's context, a conversation).
  Map<String, Object? Function()> more = {};

  Map<String, Object? Function()> get routes => {
    ...more,
    '/agents/a/activity-log': () => <Object?>[],
    '/agents/a/workers': () {
      reads++;
      return workers();
    },
    '/agents/a/workers/worker-w1-abc/timeline': () => timeline(),
  };

  Map<String, Object? Function(Map<String, dynamic>?)> get queryRoutes => {
    '/agents/a/workers/recent': (_) => recent(),
  };
}

Future<(AgentPanelWorkspace, AgentPanelClient)> _open(
  WidgetTester t,
  _Server server, {
  bool flag = true,
  bool canControlRuntime = true,
  List<Map<String, dynamic>> machines = agentPanelMachines,
  Map<String, dynamic> agent = agentPanelAgent,
}) => pumpAgentPanel(
  t,
  agent: agent,
  tab: AgentDetailTab.activity,
  toastHost: true,
  flags: flag ? const {'worker_v1'} : const {},
  canControlRuntime: canControlRuntime,
  machines: machines,
  routes: server.routes,
  queryRoutes: server.queryRoutes,
);

Finder get _segment => find.byKey(const ValueKey('activity-view-subagents'));

Future<void> _openWorkers(WidgetTester t) async {
  await t.tap(_segment);
  await t.pumpAndSettle();
}

Finder _stop(String worker) => find.byKey(ValueKey('worker-stop-$worker'));

/// The Stop requests among the workspace's writes.
List<(String, String, dynamic)> _stops(AgentPanelWorkspace w) => [
  for (final c in w.calls)
    if (c.$2.contains('/workers/')) c,
];

/// The agent's Workers changed (the nudge with a new digest).
void _nudge(AgentPanelClient client, String digest) => client.stream.add(
  RaftEvent('agent:workers:changed', {
    'agentId': 'a',
    'digest': digest,
    'receivedAt': _ago(Duration.zero),
  }),
);

Future<void> _confirmStop(WidgetTester t, {String worker = 'w1'}) async {
  await t.tap(_stop(worker));
  await t.pumpAndSettle();
  await t.tap(find.byKey(const ValueKey('worker-stop-confirm')));
  await t.pumpAndSettle();
}

void main() {
  setUp(() async {
    DevicePreferences.reset();
    SharedPreferences.setMockInitialValues({});
    DevicePreferences.adopt(await SharedPreferences.getInstance());
  });
  tearDown(DevicePreferences.reset);

  group('reads (agentWorkers.ts)', () {
    test('a known read keeps well-formed rows; anything else is unknown', () {
      final read = WorkersRead.parse(
        _known([
          _row(),
          {'worker': 'w2'},
          'junk',
        ], ageMs: 4000),
      )!;
      expect(read.workers.map((r) => r.worker), ['w1']);
      expect(read.ageMs, 4000);
      expect(read.digest, 'd1');
      expect(WorkersRead.parse({'status': 'unknown'}), isNull);
      expect(WorkersRead.parse(const <Object?>[]), isNull);
    });

    test('#22: full and post-only holdings, and a Worker that holds none', () {
      final row = WorkersReadRow.parse(
        _row(
          conversations: [
            {'mode': 'full', 'object': '#eng:#7', 'objectKind': 'task'},
            {'mode': 'post', 'object': '#ops'},
            {'mode': 'full', 'object': '#eng:ab12', 'objectKind': 'thread'},
          ],
        ),
      )!;
      expect(row.fullObjects, ['#eng:#7', '#eng:ab12']);
      expect(row.postObjects, ['#ops']);
      final none = WorkersReadRow.parse(_row(object: null, conversations: []))!;
      expect(none.fullObjects, isEmpty);
      expect(WorkersReadRow.parse(_row(object: '#a:#1'))!.fullObjects, [
        '#a:#1',
      ]);
    });

    test('recent rows and timeline events need their ids', () {
      expect(
        RecentWorker.parse({
          'launchId': 'worker-w1-x',
          'worker': 'w1',
          'startedAt': _ago(Duration.zero),
          'handedBack': 2,
        })!.handedBack,
        2,
      );
      expect(RecentWorker.parse({'worker': 'w1'}), isNull);
      expect(WorkerTimelineEvent.parse(_event(3, 'ended', {}))!.seq, 3);
      expect(WorkerTimelineEvent.parse({'kind': 'ended'}), isNull);
    });

    test('why a Worker ended, in the ended record words', () {
      String? reason(String r, {String? by, String? on}) => workerEndReason(
        r,
        'alpha',
        translate: _plain,
        stoppedBy: by,
        waitingOn: on,
      );
      expect(reason('done'), 'finished');
      expect(reason('stopped_by', by: 'bob'), 'stopped by @bob');
      expect(reason('stopped_by_person'), 'stopped by a person');
      expect(reason('stopped'), 'stopped by @alpha');
      expect(reason('waiting_on', on: 'eve'), 'paused, waiting on @eve');
      expect(reason('turn_failed'), 'it hit an error');
      expect(reason('something_new'), isNull);
    });
  });

  group('the Workers view', () {
    testWidgets('flag off: Subagents as before, nothing of the Workers read', (
      t,
    ) async {
      final server = _Server();
      await _open(t, server, flag: false);
      expect(_segment, findsNothing);
      expect(server.reads, 0);
    });

    testWidgets('flag on: the Workers segment counts them and lists the row', (
      t,
    ) async {
      final server = _Server()
        ..workers = () => _known([
          _row(
            progress: {
              'text': 'Wrote the parser',
              'at': _ago(const Duration(minutes: 4)),
            },
          ),
        ]);
      await _open(t, server);
      expect(
        find.descendant(of: _segment, matching: find.text('Workers')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: _segment, matching: find.text('1')),
        findsOneWidget,
      );
      final readsBefore = server.reads;
      await _openWorkers(t);
      // Opening the view reads its rows at once.
      expect(server.reads, readsBefore + 1);
      expect(find.byKey(const ValueKey('workers-heading')), findsOneWidget);
      expect(
        find.textContaining('#eng:#7 · claude-opus-5-5 · 12m '),
        findsOneWidget,
      );
      expect(
        find.textContaining(' · progress 4 minutes ago: Wrote the parser'),
        findsOneWidget,
      );
      expect(_stop('w1'), findsOneWidget);
    });

    testWidgets('marks: stalled and a person waiting are warnings', (t) async {
      final server = _Server()
        ..workers = () => _known([
          _row(stalled: true, doing: 'model'),
          _row(
            worker: 'w2',
            launchId: 'worker-w2-x',
            waiting: const Duration(minutes: 3),
            waitingFrom: 'alice',
          ),
          _row(
            worker: 'w3',
            launchId: 'worker-w3-x',
            doing: 'tool',
            tool: 'Bash',
            inToolForMs: 12 * 60000,
          ),
        ]);
      await _open(t, server);
      await _openWorkers(t);
      expect(find.textContaining('No activity for 10m · '), findsOneWidget);
      expect(find.textContaining('@alice waiting 3m · '), findsOneWidget);
      expect(find.textContaining('In Bash for 12m · '), findsOneWidget);
    });

    testWidgets('unknown: the heading and why, and no empty state', (t) async {
      final server = _Server()..workers = () => {'status': 'unknown'};
      await _open(t, server);
      await _openWorkers(t);
      expect(
        find.text("Can't see this agent's Workers right now."),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('workers-empty')), findsNothing);
    });

    testWidgets('a failed read is unknown too', (t) async {
      final server = _Server()
        ..workers = () => throw _refused('worker_v1_off', status: 404);
      await _open(t, server);
      await _openWorkers(t);
      expect(find.byKey(const ValueKey('workers-unknown')), findsOneWidget);
    });

    testWidgets('no Workers and no sub-agents: the empty state', (t) async {
      final server = _Server()..workers = () => _known([]);
      await _open(t, server);
      await _openWorkers(t);
      expect(find.text('No Workers right now'), findsOneWidget);
      expect(find.byKey(const ValueKey('workers-heading')), findsNothing);
    });

    testWidgets('stale: how old, no marks, Stop disabled with its reason', (
      t,
    ) async {
      final server = _Server()
        ..workers = () => _known(
          [_row(stalled: true, doing: 'model')],
          stale: true,
          ageMs: 120000,
        );
      final (w, _) = await _open(t, server);
      await _openWorkers(t);
      expect(find.text('Last seen 2 minutes ago'), findsOneWidget);
      expect(find.textContaining('No activity'), findsNothing);
      final stop = t.widget<RaftButton>(_stop('w1'));
      expect(stop.disabled, isTrue);
      expect(stop.tooltip, contains("hasn't reported its Workers"));
      await t.tap(_stop('w1'), warnIfMissed: false);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('worker-stop-dialog')), findsNothing);
      // The disabled Stop is its own target: the row does not open.
      expect(find.byKey(const ValueKey('worker-timeline')), findsNothing);
      expect(_stops(w), isEmpty);
    });

    testWidgets('Computer offline: Stop disabled; no Stop without control', (
      t,
    ) async {
      await _open(
        t,
        _Server(),
        machines: const [
          {'id': 'm1', 'name': 'Studio Mac', 'status': 'offline'},
        ],
      );
      await _openWorkers(t);
      final stop = t.widget<RaftButton>(_stop('w1'));
      expect(stop.disabled, isTrue);
      expect(stop.tooltip, "This agent's Computer is offline.");
      await t.tap(_stop('w1'), warnIfMissed: false);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('worker-stop-dialog')), findsNothing);
      expect(find.byKey(const ValueKey('worker-timeline')), findsNothing);
    });

    testWidgets('no Stop without the runtime authority', (t) async {
      await _open(t, _Server(), canControlRuntime: false);
      await _openWorkers(t);
      expect(find.byKey(const ValueKey('workers-heading')), findsOneWidget);
      expect(_stop('w1'), findsNothing);
    });

    testWidgets('worker_v1 turned off while it is open: the Workers go', (
      t,
    ) async {
      final server = _Server();
      final (w, client) = await _open(t, server);
      await _openWorkers(t);
      expect(find.byKey(const ValueKey('workers-heading')), findsOneWidget);
      client
        ..flags.remove('worker_v1')
        ..flagsOff.add('worker_v1');
      WorkerV1Flag.of(w).reevaluate();
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('workers-heading')), findsNothing);
      expect(_stop('w1'), findsNothing);
      final reads = server.reads;
      _nudge(client, 'd9');
      await t.pumpAndSettle();
      expect(server.reads, reads);
    });
  });

  group('freshness and fences (agentWorkers.ts)', () {
    AgentPanelWorkspace workspace({
      Map<String, Object? Function()> routes = const {},
      Map<String, Object? Function(Map<String, dynamic>?)> queryRoutes =
          const {},
    }) {
      final client = AgentPanelClient()..selectServer('s');
      final w = AgentPanelWorkspace(
        client,
        routes: routes,
        queryRoutes: queryRoutes,
      )..server = RaftRecord({'id': 's', 'name': 'Fixture', 'role': 'owner'});
      addTearDown(() async {
        w.dispose();
        await client.stream.close();
      });
      return w;
    }

    testWidgets('back on the Workers view after a while: stale at once', (
      t,
    ) async {
      var clock = 1000000;
      final w = workspace(
        routes: {
          '/agents/a/workers': () => _known([_row()]),
        },
      );
      final view = AgentWorkers(w: w, agentId: 'a', now: () => clock);
      await t.pump();
      expect(view.status, AgentWorkersStatus.known);
      expect(view.stale, isFalse);
      // The Overview was shown meanwhile: no freshness tick ran.
      clock += 70000;
      view.panelOpen = true;
      expect(view.stale, isTrue);
      view.dispose();
    });

    testWidgets('a recent or timeline read for another server is dropped', (
      t,
    ) async {
      final recent = Completer<Object?>(), timeline = Completer<Object?>();
      final w = workspace(
        routes: {
          '/agents/a/workers/worker-w1-abc/timeline': () => timeline.future,
        },
        queryRoutes: {'/agents/a/workers/recent': (_) => recent.future},
      );
      final launches = RecentWorkersReader(w: w, agentId: 'a')
        ..liveChanged(['worker-w1-abc']);
      final events = WorkerTimelineReader(
        w: w,
        agentId: 'a',
        launchId: 'worker-w1-abc',
      )..load('k');
      await t.pump();
      w.server = RaftRecord({'id': 's2', 'name': 'Other', 'role': 'owner'});
      recent.complete({
        'workers': [
          {
            'launchId': 'worker-w1-abc',
            'worker': 'w1',
            'startedAt': _ago(Duration.zero),
          },
        ],
      });
      timeline.complete({
        'events': [_event(1, 'ended', {})],
      });
      await t.pump();
      expect(launches.workers, isNull);
      expect(events.status, WorkerTimelineStatus.loading);
      launches.dispose();
      events.dispose();
    });
  });

  group('the nudge and reconnect', () {
    testWidgets('a new digest reads again; its own digest, another agent no', (
      t,
    ) async {
      final server = _Server();
      final (_, client) = await _open(t, server);
      final before = server.reads;
      void nudge(String agent, String digest) => client.stream.add(
        RaftEvent('agent:workers:changed', {
          'agentId': agent,
          'digest': digest,
          'receivedAt': _ago(Duration.zero),
        }),
      );
      nudge('a', 'd1');
      nudge('b', 'd9');
      await t.pumpAndSettle();
      expect(server.reads, before);
      server.workers = () => _known([], digest: 'd2');
      nudge('a', 'd2');
      await t.pumpAndSettle();
      expect(server.reads, before + 1);
      expect(
        find.descendant(of: _segment, matching: find.text('0')),
        findsOneWidget,
      );
      client.stream.add(const RaftEvent('connected', null));
      await t.pumpAndSettle();
      expect(server.reads, before + 2);
    });
  });

  group('Stop (stopWorkerWithFeedback)', () {
    testWidgets('confirms, posts the stop, says so and drops the row', (
      t,
    ) async {
      final server = _Server();
      final (w, _) = await _open(t, server);
      await _openWorkers(t);
      w.onCommand = (m, p, d) async => {'outcome': 'stopped'};
      await t.tap(_stop('w1'));
      await t.pumpAndSettle();
      expect(find.text('Stop w1?'), findsOneWidget);
      expect(find.text('#eng:#7 goes back to @alpha.'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('worker-stop-confirm')));
      await t.pumpAndSettle();
      expect(_stops(w).single.$1, 'POST');
      expect(_stops(w).single.$2, '/agents/a/workers/w1/stop');
      expect(
        find.text('Stopped w1. #eng:#7 is back with @alpha.'),
        findsOneWidget,
      );
      expect(_stop('w1'), findsNothing);
      // The rows are read again shortly.
      final before = server.reads;
      server.workers = () => _known([]);
      await t.pump(const Duration(seconds: 3));
      await t.pumpAndSettle();
      expect(server.reads, before + 1);
    });

    testWidgets('one that had already ended', (t) async {
      final (w, _) = await _open(t, _Server());
      await _openWorkers(t);
      w.onCommand = (m, p, d) async => {'outcome': 'not_found'};
      await _confirmStop(t);
      expect(find.text('w1 had already ended.'), findsOneWidget);
    });

    testWidgets('the coded refusals say why and offer no Retry', (t) async {
      final (w, _) = await _open(t, _Server());
      await _openWorkers(t);
      w.onCommand = (m, p, d) async => throw _refused('workers_snapshot_stale');
      await _confirmStop(t);
      expect(
        find.textContaining('Nothing was stopped: this agent'),
        findsOneWidget,
      );
      expect(find.text('Retry'), findsNothing);
      // The row stays: nothing was stopped.
      expect(_stop('w1'), findsOneWidget);
      w.onCommand = (m, p, d) async =>
          throw _refused('computer_upgrade_required');
      await _confirmStop(t);
      expect(
        find.text("Upgrade this agent's Computer to stop a Worker."),
        findsOneWidget,
      );
      w.onCommand = (m, p, d) async => throw _refused('computer_offline');
      await _confirmStop(t);
      expect(find.text("This agent's Computer is offline."), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
    });

    testWidgets('a plain failure offers Retry, and Retry stops it', (t) async {
      final (w, _) = await _open(t, _Server());
      await _openWorkers(t);
      var calls = 0;
      w.onCommand = (m, p, d) async {
        calls++;
        if (calls == 1) throw RaftApiException('down', status: 503);
        return {'outcome': 'stopped'};
      };
      await _confirmStop(t);
      expect(find.text("Couldn't stop w1."), findsOneWidget);
      expect(_stop('w1'), findsOneWidget);
      await t.tap(find.text('Retry'));
      await t.pumpAndSettle();
      expect(calls, 2);
      expect(find.textContaining('Stopped w1.'), findsOneWidget);
      expect(_stop('w1'), findsNothing);
    });

    testWidgets('#22: several conversations, or none', (t) async {
      final server = _Server()
        ..workers = () => _known([
          _row(
            conversations: [
              {'mode': 'full', 'object': '#eng:#7', 'objectKind': 'task'},
              {'mode': 'full', 'object': '#eng:#8', 'objectKind': 'task'},
            ],
          ),
          _row(
            worker: 'w2',
            launchId: 'worker-w2-x',
            object: null,
            conversations: [],
          ),
        ]);
      final (w, _) = await _open(t, server);
      await _openWorkers(t);
      expect(find.textContaining('holds no conversation'), findsOneWidget);
      w.onCommand = (m, p, d) async => {'outcome': 'stopped'};
      await t.tap(_stop('w1'));
      await t.pumpAndSettle();
      expect(
        find.text('#eng:#7 and #eng:#8 go back to @alpha.'),
        findsOneWidget,
      );
      await t.tap(find.byKey(const ValueKey('worker-stop-confirm')));
      await t.pumpAndSettle();
      expect(
        find.text('Stopped w1. #eng:#7 and #eng:#8 are back with @alpha.'),
        findsOneWidget,
      );
      await t.tap(_stop('w2'));
      await t.pumpAndSettle();
      expect(
        find.text('It holds no conversation, so nothing goes back to @alpha.'),
        findsOneWidget,
      );
    });

    testWidgets('its row went while the dialog was open: Stop still asks', (
      t,
    ) async {
      final server = _Server();
      final (w, client) = await _open(t, server);
      await _openWorkers(t);
      w.onCommand = (m, p, d) async => {'outcome': 'not_found'};
      await t.tap(_stop('w1'));
      await t.pumpAndSettle();
      server.workers = () => _known([], digest: 'd2');
      _nudge(client, 'd2');
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('worker-row-w1')), findsNothing);
      await t.tap(find.byKey(const ValueKey('worker-stop-confirm')));
      await t.pumpAndSettle();
      expect(_stops(w), hasLength(1));
      expect(find.byKey(const ValueKey('worker-stop-dialog')), findsNothing);
      expect(find.text('w1 had already ended.'), findsOneWidget);
    });

    testWidgets('its row went while the Stop was out: it still says so', (
      t,
    ) async {
      final server = _Server();
      final (w, client) = await _open(t, server);
      await _openWorkers(t);
      final reply = Completer<Object?>();
      w.onCommand = (m, p, d) => reply.future;
      await t.tap(_stop('w1'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('worker-stop-confirm')));
      await t.pump();
      server.workers = () => _known([], digest: 'd2');
      _nudge(client, 'd2');
      await t.pump();
      expect(find.byKey(const ValueKey('worker-row-w1')), findsNothing);
      reply.complete({'outcome': 'stopped'});
      await t.pumpAndSettle();
      expect(
        find.text('Stopped w1. #eng:#7 is back with @alpha.'),
        findsOneWidget,
      );
    });

    testWidgets('Retry still stops once its row went (the timeline opened)', (
      t,
    ) async {
      final (w, _) = await _open(t, _Server());
      await _openWorkers(t);
      var calls = 0;
      w.onCommand = (m, p, d) async {
        calls++;
        if (calls == 1) throw RaftApiException('down', status: 503);
        return {'outcome': 'stopped'};
      };
      await _confirmStop(t);
      expect(find.text("Couldn't stop w1."), findsOneWidget);
      await t.tap(find.text('w1'));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('worker-timeline')), findsOneWidget);
      await t.tap(find.text('Retry'));
      await t.pumpAndSettle();
      expect(calls, 2);
      expect(find.textContaining('Stopped w1.'), findsOneWidget);
    });

    testWidgets('Retry does nothing for another account', (t) async {
      final (w, client) = await _open(t, _Server());
      await _openWorkers(t);
      w.onCommand = (m, p, d) async =>
          throw RaftApiException('down', status: 503);
      await _confirmStop(t);
      expect(find.text("Couldn't stop w1."), findsOneWidget);
      client.user = RaftRecord({'id': 'bob', 'displayName': 'Bob'});
      await t.tap(find.text('Retry'));
      await t.pumpAndSettle();
      expect(_stops(w), hasLength(1));
    });
  });

  group('recent launches and a timeline', () {
    Map<String, dynamic> ended({String launch = 'worker-w1-abc'}) => {
      'launchId': launch,
      'worker': 'w1',
      'object': '#eng:#7',
      'objectKind': 'task',
      'startedAt': _ago(const Duration(minutes: 30)),
      'endedAt': _ago(const Duration(minutes: 5)),
      'reason': 'done',
      'handedBack': 1,
    };

    List<Map<String, dynamic>> events() => [
      _event(1, 'handed_out', {
        'object': '#eng:#7',
        'objectKind': 'task',
        'model': 'claude-opus-5-5',
      }, ago: const Duration(minutes: 30)),
      _event(2, 'delivered', {
        'messageId': 'm1',
        'sender': 'human',
        'via': 'new_turn',
      }),
      _event(3, 'turn_started', {'turn': 1, 'inputs': <String>[]}),
      _event(4, 'turn_ended', {
        'turn': 1,
        'outcome': 'completed',
        'durationMs': 65000,
        'toolCalls': 3,
        'sent': ['m2'],
        'tokens': {'input': 1000, 'output': 234},
      }),
      _event(5, 'reported', {'reportKind': 'needs_parent'}),
      _event(6, 'quiet', {
        'doing': 'model',
        'quietSinceAt': _ago(const Duration(minutes: 17)),
      }),
      _event(7, 'ended', {
        'reason': 'done',
        'handedBack': 1,
        'durationMs': 25 * 60000,
      }),
    ];

    testWidgets('"Recently ended" opens a launch; Back returns to the list', (
      t,
    ) async {
      final server = _Server();
      server.workers = () => _known([]);
      server.recent = () => {
        'workers': [
          ended(),
          ended(), // A repeat of one launch is one row.
          {...ended(launch: 'worker-w2-x'), 'endedAt': null},
        ],
      };
      server.timeline = () => {'launchId': 'worker-w1-abc', 'events': events()};
      await _open(t, server);
      await _openWorkers(t);
      expect(find.text('Recently ended'), findsOneWidget);
      expect(
        find.text('#eng:#7 · finished · ran 25m · 1 handed back'),
        findsOneWidget,
      );
      await t.tap(find.text('w1'));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('worker-timeline')), findsOneWidget);
      expect(find.text('w1 · #eng:#7'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('worker-timeline-state-Completed')),
        findsOneWidget,
      );
      expect(find.text('Handed out by @alpha'), findsOneWidget);
      // A turn's start folds into its end; a word only to the parent is out.
      expect(find.text('Turn 1 · 1m 5s · 3 tool calls'), findsOneWidget);
      expect(find.text('Turn 1 · running'), findsNothing);
      expect(find.text('1 message sent'), findsOneWidget);
      expect(find.text('1.2K tokens'), findsOneWidget);
      // Silent in the model: a warning, with its icon.
      expect(find.textContaining('No activity for 12m'), findsOneWidget);
      expect(find.text('Finished · ran 25m'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('worker-timeline-message-m1')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('worker-stop-w1')), findsNothing);
      await t.tap(find.byKey(const ValueKey('subagent-back')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('worker-timeline')), findsNothing);
      expect(find.text('Recently ended'), findsOneWidget);
    });

    group('View message (useOpenMessage, messagePlace.ts)', () {
      /// A task message's context and its conversation (`type: task`).
      Map<String, Object? Function()> taskMessage(
        String message,
        String task, {
        Future<void>? answered,
      }) => {
        '/messages/context/$message': () async {
          await answered;
          return {
            'targetMessageId': message,
            'messages': [
              {'id': message, 'channelId': 'tc-$task'},
            ],
          };
        },
        '/channels/tc-$task': () => {
          'id': 'tc-$task',
          'type': 'task',
          'parentChannelId': 'c-eng',
          'taskId': task,
        },
      };

      Future<AgentPanelWorkspace> openTimeline(
        WidgetTester t,
        Map<String, Object? Function()> more,
      ) async {
        final server = _Server();
        server.workers = () => _known([]);
        server.recent = () => {
          'workers': [ended()],
        };
        server.timeline = () => {
          'launchId': 'worker-w1-abc',
          'events': [
            ...events(),
            _event(8, 'human_waiting', {
              'messageId': 'm2',
              'sinceAt': _ago(const Duration(minutes: 9)),
            }),
            _event(9, 'handed_to_parent', {
              'messageId': 'm3',
              'reason': 'ended',
            }),
          ],
        };
        server.more = more;
        final (w, _) = await _open(t, server);
        await _openWorkers(t);
        await t.tap(find.text('w1'));
        await t.pumpAndSettle();
        return w;
      }

      Finder link(String id) =>
          find.byKey(ValueKey('worker-timeline-message-$id'));

      Future<void> view(WidgetTester t, String id) async {
        await t.ensureVisible(link(id));
        await t.tap(link(id));
      }

      testWidgets('a task message opens its task over its channel', (t) async {
        final w = await openTimeline(t, taskMessage('m1', 't1'));
        await view(t, 'm1');
        await t.pumpAndSettle();
        expect(w.location.route, RaftRoute.channel);
        expect(w.location.entityId, 'c-eng');
        expect(w.location.query('task'), 'c-eng:task:t1');
        expect(w.location.query('taskMsg'), 't1:m1');
        expect(w.channel?.id, isNot('tc-t1'));
      });

      testWidgets('only the latest click opens, and none once it closed', (
        t,
      ) async {
        final first = Completer<void>(), slow = Completer<void>();
        final w = await openTimeline(t, {
          ...taskMessage('m1', 't1', answered: first.future),
          ...taskMessage('m2', 't2'),
          ...taskMessage('m3', 't3', answered: slow.future),
        });
        await view(t, 'm1');
        await t.pump();
        await view(t, 'm2');
        await t.pumpAndSettle();
        expect(w.location.query('task'), 'c-eng:task:t2');
        first.complete();
        await t.pumpAndSettle();
        expect(w.location.query('task'), 'c-eng:task:t2');
        await view(t, 'm3');
        await t.pump();
        await t.tap(find.byKey(const ValueKey('subagent-back')));
        await t.pumpAndSettle();
        slow.complete();
        await t.pumpAndSettle();
        expect(w.location.query('task'), 'c-eng:task:t2');
      });

      testWidgets('a message it cannot find says so', (t) async {
        await openTimeline(t, {
          '/messages/context/m1': () => {'messages': <Object?>[]},
        });
        await view(t, 'm1');
        await t.pumpAndSettle();
        expect(find.text('Message not found'), findsOneWidget);
      });
    });

    testWidgets('a live row opens its timeline with Stop; 404 is unavailable', (
      t,
    ) async {
      final server = _Server()
        ..timeline = () =>
            throw _refused('worker_timeline_not_found', status: 404);
      await _open(t, server);
      await _openWorkers(t);
      await t.tap(find.text('w1'));
      await t.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('worker-timeline-state-Working')),
        findsOneWidget,
      );
      expect(find.text("Can't open this Worker's timeline"), findsOneWidget);
      expect(_stop('w1'), findsOneWidget);
    });

    testWidgets('a live row that went reads the recent launches again', (
      t,
    ) async {
      var recentReads = 0;
      final server = _Server();
      server.recent = () {
        recentReads++;
        return {'workers': <Object?>[]};
      };
      final (_, client) = await _open(t, server);
      await _openWorkers(t);
      expect(recentReads, 1);
      server.workers = () => _known([], digest: 'd2');
      client.stream.add(
        RaftEvent('agent:workers:changed', {
          'agentId': 'a',
          'digest': 'd2',
          'receivedAt': _ago(Duration.zero),
        }),
      );
      await t.pumpAndSettle();
      expect(recentReads, 2);
      // Its `ended` can reach the server later: once more shortly.
      await t.pump(const Duration(seconds: 3));
      await t.pumpAndSettle();
      expect(recentReads, 3);
    });

    testWidgets('an open live timeline moves on when the launch ends', (
      t,
    ) async {
      var timelineReads = 0;
      final server = _Server();
      server.timeline = () {
        timelineReads++;
        return {
          'launchId': 'worker-w1-abc',
          'events': timelineReads == 1 ? events().take(4).toList() : events(),
        };
      };
      final (_, client) = await _open(t, server);
      await _openWorkers(t);
      await t.tap(find.text('w1'));
      await t.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('worker-timeline-state-Working')),
        findsOneWidget,
      );
      expect(find.text('Finished · ran 25m'), findsNothing);
      server.workers = () => _known([], digest: 'd2');
      server.recent = () => {
        'workers': [ended()],
      };
      _nudge(client, 'd2');
      await t.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('worker-timeline-state-Completed')),
        findsOneWidget,
      );
      expect(find.text('Finished · ran 25m'), findsOneWidget);
      expect(_stop('w1'), findsNothing);
      expect(timelineReads, greaterThan(1));
      await t.pump(const Duration(seconds: 3));
      await t.pumpAndSettle();
    });

    testWidgets('an empty progress line is "Progress reported"', (t) async {
      final server = _Server();
      server.timeline = () => {
        'launchId': 'worker-w1-abc',
        'events': [
          _event(1, 'reported', {'reportKind': 'progress', 'text': ''}),
        ],
      };
      await _open(t, server);
      await _openWorkers(t);
      await t.tap(find.text('w1'));
      await t.pumpAndSettle();
      expect(find.text('Progress reported'), findsOneWidget);
      expect(find.textContaining('Progress: '), findsNothing);
    });
  });

  test('token counts in short (intl compact notation)', () {
    expect(compactWorkerTokens(950), '950');
    expect(compactWorkerTokens(1234), '1.2K');
    expect(compactWorkerTokens(999949), '999.9K');
    expect(compactWorkerTokens(999950), '1M');
    expect(compactWorkerTokens(3400000), '3.4M');
    expect(compactWorkerTokens(999950000), '1B');
  });
}
