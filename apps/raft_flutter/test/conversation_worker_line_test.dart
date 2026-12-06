// Web 1.45 Worker v1 conversation line and ended record
// (components/message/conversationWorkerState.ts, WorkerConversationLine.tsx,
// agent/workerObservabilityText.ts, WorkerEndedRecordRow.tsx; server
// routes/conversationWorkerState.ts, `conversation:worker:state`).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart' show RequestOptions;
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/agent_typing_store.dart';
import 'package:raft_flutter/data/device_preferences.dart';
import 'package:raft_flutter/data/thread_visit.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/chat_view.dart';
import 'package:raft_flutter/features/composer_directory.dart'
    show rememberChannelRoster;
import 'package:raft_flutter/features/conversation_worker_state.dart';
import 'package:raft_flutter/features/worker_conversation_line.dart';
import 'package:raft_flutter/features/worker_ended_record.dart';
import 'package:raft_flutter/features/worker_observability_text.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'message_presentation_test.dart' show MessageAdapter, fixture;

const _c = '11111111-1111-4111-8111-111111111111';
const _root = '22222222-2222-4222-8222-222222222222';
const _a1 = '33333333-3333-4333-8333-333333333333';
const _a2 = '44444444-4444-4444-8444-444444444444';
const WorkerConversationTarget thread = (
  channelId: _c,
  parentMessageId: _root,
  taskId: null,
);

final t0 = DateTime.utc(2026, 12, 1, 10);
int at(Duration d) => t0.add(d).millisecondsSinceEpoch;
String iso(Duration d) => t0.add(d).toIso8601String();

Map<String, dynamic> wire({
  String agent = _a1,
  String state = 'handling',
  String? worker = 'w3',
  Duration since = Duration.zero,
  Duration? waitingSince,
  String? waitingFrom,
  String? doing,
  String? tool,
  Duration? quietSince,
  String channel = _c,
  String? parent = _root,
}) => {
  'channelId': channel,
  'parentMessageId': ?parent,
  'agentId': agent,
  'worker': ?worker,
  'state': state,
  'sinceAt': iso(since),
  if (waitingSince != null) 'waitingSinceAt': iso(waitingSince),
  'waitingFrom': ?waitingFrom,
  'doing': ?doing,
  'tool': ?tool,
  if (quietSince != null) 'quietSinceAt': iso(quietSince),
};

HeldConversationWorkerState held(
  Map<String, dynamic> data, {
  Duration seen = Duration.zero,
}) => HeldConversationWorkerState(
  state: ConversationWorkerState.parse(data)!,
  stateSeenAtMs: at(seen),
  doingSeenAtMs: at(seen),
  receivedAtMs: at(seen),
);

String plain(String source, Map<String, Object?> values) =>
    source.replaceAllMapped(RegExp(r'\{(\w+)\}'), (m) => '${values[m[1]]}');

WorkerLineParts? line(
  Map<String, dynamic> data,
  Duration now, {
  String? agent = 'sage',
  bool reduced = false,
  Duration seen = Duration.zero,
}) => conversationWorkerLine(
  held(data, seen: seen),
  agent,
  at(now),
  translate: plain,
  reduced: reduced,
);

void main() {
  // The flag's evaluation is remembered on the device.
  setUp(() async {
    DevicePreferences.reset();
    SharedPreferences.setMockInitialValues({});
    DevicePreferences.adopt(await SharedPreferences.getInstance());
  });
  tearDown(DevicePreferences.reset);

  group('wording (workerObservabilityText.ts)', () {
    test('spans are whole minutes, at least one', () {
      String span(Duration d) => workerSpan(d.inMilliseconds, translate: plain);
      expect(span(const Duration(seconds: 20)), '1m');
      expect(span(const Duration(minutes: 12)), '12m');
      expect(span(const Duration(minutes: 125)), '2h 5m');
      expect(span(const Duration(days: 3, hours: 4, minutes: 9)), '3d 4h');
    });

    test('handling: the time, then the tool unless reduced', () {
      // In the tool for 7 minutes as this app saw it: still the working line.
      final working = line(
        wire(doing: 'tool', tool: 'Bash'),
        const Duration(minutes: 12),
        seen: const Duration(minutes: 5),
      )!;
      expect(working.who, 'Worker w3 of @sage is handling this');
      expect(working.tail, '12m · running Bash');
      expect(working.tone, WorkerLineTone.normal);
      expect(
        line(
          wire(doing: 'tool', tool: 'Bash'),
          const Duration(minutes: 12),
          reduced: true,
        )!.tail,
        '12m',
      );
      // Seen in the same tool for 10 minutes or more.
      expect(
        line(
          wire(doing: 'tool', tool: 'Bash'),
          const Duration(minutes: 12),
        )!.tail,
        'in Bash for 12m',
      );
      expect(
        line(wire(worker: null), const Duration(minutes: 1))!.who,
        'A Worker of @sage is handling this',
      );
      expect(
        line(wire(), const Duration(minutes: 1), agent: null)!.who,
        'A Worker is handling this',
      );
    });

    test('in one tool for 10 minutes or more', () {
      final parts = line(
        wire(
          doing: 'tool',
          tool: 'Bash',
          quietSince: const Duration(minutes: 3),
        ),
        const Duration(minutes: 15),
      )!;
      expect(parts.who, 'Worker w3 of @sage');
      expect(parts.tail, 'in Bash for 12m');
      expect(parts.tone, WorkerLineTone.normal);
    });

    test('a person waiting warns from two minutes', () {
      final soon = line(
        wire(
          state: 'waiting',
          waitingSince: const Duration(minutes: 5),
          waitingFrom: 'alice',
        ),
        const Duration(minutes: 6),
      )!;
      expect(soon.tail, '@alice waiting 1m');
      expect(soon.tone, WorkerLineTone.normal);
      final late = line(
        wire(state: 'waiting', waitingSince: const Duration(minutes: 5)),
        const Duration(minutes: 8),
      )!;
      expect(late.tail, 'someone waiting 3m');
      expect(late.tone, WorkerLineTone.warningTail);
    });

    test('handed back: the whole line is a warning', () {
      final parts = line(
        wire(
          state: 'handed_back',
          worker: null,
          waitingSince: const Duration(minutes: 2),
          waitingFrom: 'alice',
        ),
        const Duration(minutes: 5),
      )!;
      expect(parts.who, "@alice's message went back to @sage");
      expect(parts.tail, 'waiting 3m');
      expect(parts.tone, WorkerLineTone.warningAll);
      expect(
        line(
          wire(state: 'handed_back', worker: null),
          const Duration(minutes: 5),
          agent: null,
        )!.who,
        'A message went back to its agent',
      );
    });

    test('stalled: no activity, from the state or the tab\'s guess', () {
      final told = line(
        wire(state: 'stalled', quietSince: const Duration(minutes: 1)),
        const Duration(minutes: 13),
      )!;
      expect(told.who, 'Worker w3 of @sage');
      expect(told.tail, 'no activity for 12m');
      expect(told.tone, WorkerLineTone.warningTail);
      // No time and no Worker name: the working line.
      expect(
        line(
          wire(state: 'stalled', worker: null),
          const Duration(minutes: 13),
        )!.who,
        'A Worker of @sage is handling this',
      );
      // A Worker name without a time: 10 minutes before this tab saw it.
      expect(
        line(
          wire(state: 'stalled'),
          const Duration(minutes: 4),
          seen: const Duration(minutes: 2),
        )!.tail,
        'no activity for 12m',
      );
    });

    test('several agents: one line, the longest time or the most urgent', () {
      final a = line(wire(), const Duration(minutes: 30))!;
      final b = line(
        wire(agent: _a2, since: const Duration(minutes: 20)),
        const Duration(minutes: 30),
      )!;
      final both = combineWorkerLines([a, b], translate: plain);
      expect(both.who, '2 Workers are handling this');
      expect(both.tail, '30m');
      final waiting = line(
        wire(
          agent: _a2,
          state: 'waiting',
          waitingSince: const Duration(minutes: 20),
        ),
        const Duration(minutes: 30),
      )!;
      final urgent = combineWorkerLines([a, waiting], translate: plain);
      expect(urgent.tail, 'someone waiting 10m');
      expect(urgent.tone, WorkerLineTone.warningTail);
    });

    test('a payload that is not a state is dropped', () {
      expect(ConversationWorkerState.parse(null), isNull);
      expect(
        ConversationWorkerState.parse({...wire(), 'state': 'odd'}),
        isNull,
      );
      expect(ConversationWorkerState.parse({...wire(), 'tool': 3}), isNull);
      expect(
        ConversationWorkerState.parse({...wire()}..remove('agentId')),
        isNull,
      );
      expect(ConversationWorkerState.parse(wire(parent: null)), isNotNull);
    });

    test('zh reads Web zh-cn', () {
      expect(
        raftChinese['Worker {worker} of @{agent} is handling this'],
        '@{agent} 的 Worker {worker} 正在处理',
      );
      expect(raftChinese['{minutes}m'], '{minutes} 分钟');
      expect(
        raftChinese['Workers handling this conversation'],
        '正在处理这个对话的 Worker',
      );
    });
  });

  group('store (conversationWorkerState.ts)', () {
    late WorkspaceController w;
    late MessageAdapter api;
    late List<Map<String, dynamic>> served;
    late ConversationWorkerStates store;
    late int now;

    Future<void> settle() =>
        Future<void>.delayed(const Duration(milliseconds: 30));

    Future<void> setUpStore({bool flag = true}) async {
      final (fw, fa) = await fixture('member');
      w = fw;
      api = fa;
      served = [];
      now = at(const Duration(minutes: 10));
      api.routes['POST /feature-flags/evaluate'] = (_) => {
        'evaluations': [
          {'key': 'worker_v1', 'enabled': flag},
        ],
      };
      api.routes['GET /conversations/worker-state'] = (_) => {'states': served};
      store = ConversationWorkerStates.of(w)..now = () => now;
      WorkerV1Flag.of(w);
      await settle();
    }

    List<RequestOptions> reads() => [
      for (final c in api.calls)
        if (c.path == '/conversations/worker-state') c,
    ];

    test('reads on mount, keeps pushes, forgets on the last unmount', () async {
      await setUpStore();
      addTearDown(w.dispose);
      served = [wire()];
      store.mount(thread);
      await settle();
      expect(reads().single.queryParameters, {
        'channelId': _c,
        'parentMessageId': _root,
      });
      expect(store.statesOf(thread).single.state.agentId, _a1);
      store.receive(RaftEvent('conversation:worker:state', wire(agent: _a2)));
      expect(store.statesOf(thread).map((h) => h.state.agentId), [_a1, _a2]);
      // Another conversation's push is not this one's.
      store.receive(
        RaftEvent(
          'conversation:worker:state',
          wire(agent: 'x', parent: '55555555-5555-4555-8555-555555555555'),
        ),
      );
      expect(store.statesOf(thread), hasLength(2));
      store.receive(
        RaftEvent('conversation:worker:state', wire(state: 'none')),
      );
      expect(store.statesOf(thread).single.state.agentId, _a2);
      // A reconnect reads again (later than those pushes).
      served = [];
      now += 1000;
      store.receive(const RaftEvent('connected', null));
      await settle();
      expect(reads(), hasLength(2));
      expect(store.statesOf(thread), isEmpty);
      store.mount(thread);
      store.unmount(thread);
      store.receive(RaftEvent('conversation:worker:state', wire()));
      expect(store.statesOf(thread), hasLength(1));
      store.unmount(thread);
      expect(store.statesOf(thread), isEmpty);
      store.receive(RaftEvent('conversation:worker:state', wire()));
      expect(store.statesOf(thread), isEmpty);
    });

    test('a push newer than an answer in flight wins', () async {
      await setUpStore();
      addTearDown(w.dispose);
      served = [wire(state: 'stalled')];
      store.mount(thread);
      // Pushed before the read answers.
      store.receive(
        RaftEvent('conversation:worker:state', wire(state: 'waiting')),
      );
      await settle();
      expect(store.statesOf(thread).single.state.kind, 'waiting');
      store.unmount(thread);
    });

    test('flag off: nothing is read or kept', () async {
      await setUpStore(flag: false);
      addTearDown(w.dispose);
      served = [wire()];
      store.mount(thread);
      await settle();
      store.receive(RaftEvent('conversation:worker:state', wire()));
      expect(reads(), isEmpty);
      expect(store.statesOf(thread), isEmpty);
      store.unmount(thread);
    });

    test('listens to events only while the flag is on', () async {
      await setUpStore(flag: false);
      addTearDown(w.dispose);
      store.mount(thread);
      await settle();
      expect(store.listening, isFalse);
      api.routes['POST /feature-flags/evaluate'] = (_) => {
        'evaluations': [
          {'key': 'worker_v1', 'enabled': true},
        ],
      };
      WorkerV1Flag.of(w).reevaluate();
      await settle();
      expect(store.enabled, isTrue);
      expect(store.listening, isTrue);
      api.routes['POST /feature-flags/evaluate'] = (_) => {
        'evaluations': [
          {'key': 'worker_v1', 'enabled': false},
        ],
      };
      WorkerV1Flag.of(w).reevaluate();
      await settle();
      expect(store.listening, isFalse);
      store.unmount(thread);
    });

    test('another server keeps none of this one\'s, its flag on too', () async {
      await setUpStore();
      addTearDown(w.dispose);
      void open(String id) {
        w.server = RaftRecord({'id': id, 'role': 'member'});
        w.notifyListeners();
      }

      // Both servers' flags are on and remembered on the device.
      open('s2');
      await settle();
      open('s1');
      await settle();
      expect(store.enabled, isTrue);
      served = [wire()];
      store.mount(thread);
      await settle();
      expect(store.statesOf(thread), hasLength(1));
      open('s2');
      expect(store.enabled, isTrue);
      expect(store.statesOf(thread), isEmpty);
      store.unmount(thread);
    });

    test('an answer for another server is dropped', () async {
      await setUpStore();
      addTearDown(w.dispose);
      served = [wire()];
      final gate = api.routes['GET /conversations/worker-state']!;
      var server = 's1';
      api.routes['GET /conversations/worker-state'] = (o) async {
        server = 's2';
        w.server = RaftRecord({'id': 's2', 'role': 'member'});
        return gate(o);
      };
      store.mount(thread);
      await settle();
      expect(server, 's2');
      expect(store.statesOf(thread), isEmpty);
      store.unmount(thread);
    });
  });

  group('widgets', () {
    // The line's read starts in the test's fake zone; let it answer.
    Future<void> flush(WidgetTester t) async {
      for (var i = 0; i < 3; i++) {
        await t.pump();
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
      }
      await t.pump();
    }

    Future<WorkspaceController> setUpLine(
      WidgetTester t,
      List<Map<String, dynamic>> states,
    ) async {
      final (w, api) = (await t.runAsync(() => fixture('member')))!;
      api.routes['POST /feature-flags/evaluate'] = (_) => {
        'evaluations': [
          {'key': 'worker_v1', 'enabled': true},
        ],
      };
      api.routes['GET /conversations/worker-state'] = (_) => {'states': states};
      api.routes['GET /agents'] = (_) => [
        {'id': _a1, 'name': 'sage', 'displayName': 'Sage', 'status': 'active'},
        {
          'id': _a2,
          'name': 'kirby',
          'displayName': 'Kirby',
          'status': 'active',
        },
      ];
      api.routes['GET /servers/s1/members'] = (_) => [];
      late final ConversationWorkerStates store;
      // The flag's and the conversation's reads answer outside the test's
      // fake zone; the line then shows what the store holds (the store tests
      // cover reads).
      await t.runAsync(() async {
        store = ConversationWorkerStates.of(w)
          ..now = () => at(const Duration(minutes: 12));
        await w.services.entityDirectory.preload();
        await Future<void>.delayed(const Duration(milliseconds: 30));
        store.mount(thread);
        await Future<void>.delayed(const Duration(milliseconds: 30));
      });
      addTearDown(() => store.unmount(thread));
      return w;
    }

    Widget app(Widget child, {double scale = 1}) => MaterialApp(
      theme: raftTheme(),
      home: MediaQuery(
        data: MediaQueryData(
          size: const Size(360, 800),
          textScaler: TextScaler.linear(scale),
        ),
        child: Scaffold(
          body: Align(alignment: Alignment.bottomLeft, child: child),
        ),
      ),
    );

    for (final scale in [1.0, 3.1]) {
      testWidgets('the line, its popover and an agent\'s page at ${scale}x', (
        t,
      ) async {
        t.view.physicalSize = const Size(360, 800);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final w = await setUpLine(t, [
          wire(doing: 'tool', tool: 'Bash'),
          wire(
            agent: _a2,
            worker: 'w9',
            state: 'waiting',
            waitingSince: const Duration(minutes: 1),
            waitingFrom: 'alice-with-a-very-long-handle-indeed',
          ),
        ]);
        addTearDown(w.dispose);
        await t.pumpWidget(
          app(
            WorkerConversationLine(
              controller: w,
              target: thread,
              typingAgentIds: const {},
            ),
            scale: scale,
          ),
        );
        await flush(t);
        expect(t.takeException(), isNull);
        expect(
          find.bySemanticsLabel(
            '2 Workers are handling this · @alice-with-a-very-long-handle-indeed waiting 11m',
          ),
          findsOneWidget,
        );
        await t.tap(find.byKey(const Key('agent-typing-trigger')));
        await t.pump();
        expect(find.text('Workers handling this conversation'), findsOneWidget);
        expect(find.byKey(ValueKey('working-now-row-$_a1')), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('the line steps aside while that agent types', (t) async {
      final w = await setUpLine(t, [wire()]);
      addTearDown(w.dispose);
      await t.pumpWidget(
        app(
          WorkerConversationLine(
            controller: w,
            target: thread,
            typingAgentIds: const {_a1},
          ),
        ),
      );
      await flush(t);
      expect(find.byKey(const Key('agent-typing-trigger')), findsNothing);
    });

    // Web WorkerConversationLine `agentById` (the channel's members, which in
    // a joint channel list another server's agents): an agent only the
    // channel roster knows is named from it, once that roster is read.
    testWidgets('a joint channel\'s peer agent is named from the roster', (
      t,
    ) async {
      const peer = '55555555-5555-4555-8555-555555555555';
      final w = await setUpLine(t, [wire(agent: peer)]);
      addTearDown(w.dispose);
      await t.pumpWidget(
        app(
          WorkerConversationLine(
            controller: w,
            target: thread,
            typingAgentIds: const {},
          ),
        ),
      );
      await flush(t);
      expect(
        find.bySemanticsLabel('A Worker is handling this · 12m'),
        findsOneWidget,
      );
      rememberChannelRoster(
        w,
        RaftChannel({'id': _c, 'name': 'joint', 'type': 'joint'}),
        humans: const [],
        agents: const [
          {
            'id': peer,
            'name': 'otto',
            'displayName': 'Otto',
            'serverId': 's2',
            'serverName': 'Peer',
          },
        ],
      );
      await t.pump();
      expect(
        find.bySemanticsLabel('Worker w3 of @otto is handling this · 12m'),
        findsOneWidget,
      );
      await t.tap(find.byKey(const Key('agent-typing-trigger')));
      await t.pump();
      expect(find.text('Otto'), findsOneWidget);
    });

    // Web WorkerConversationLine popover rows: the Worker's name in mono
    // after the agent's, the row's line in the line's warning ink, and an
    // agent that can't be named a plain row (no button).
    testWidgets('the popover: the Worker tag, the warning, a plain row', (
      t,
    ) async {
      const stranger = '66666666-6666-4666-8666-666666666666';
      final w = await setUpLine(t, [
        wire(),
        wire(
          agent: stranger,
          state: 'handed_back',
          worker: null,
          waitingSince: const Duration(minutes: 2),
          waitingFrom: 'alice',
        ),
      ]);
      addTearDown(w.dispose);
      await t.pumpWidget(
        app(
          WorkerConversationLine(
            controller: w,
            target: thread,
            typingAgentIds: const {},
          ),
        ),
      );
      await flush(t);
      await t.tap(find.byKey(const Key('agent-typing-trigger')));
      await t.pump();
      final named = find.byKey(ValueKey('working-now-row-$_a1'));
      final plain = find.byKey(const ValueKey('working-now-row-$stranger'));
      expect(
        t
            .widget<RaftCssText>(
              find.descendant(
                of: named,
                matching: find.byKey(const Key('working-now-tag')),
              ),
            )
            .data,
        'w3',
      );
      expect(
        find.descendant(of: named, matching: find.byType(RaftInteractive)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: plain,
          matching: find.text('A Worker of an agent here'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: plain, matching: find.byType(RaftInteractive)),
        findsNothing,
      );
      expect(
        find.descendant(
          of: plain,
          matching: find.byWidgetPredicate(
            (w) => w is RaftIcon && w.glyph == RaftGlyph.triangleAlert,
          ),
        ),
        findsOneWidget,
      );
      // Tapping the plain row neither opens anything nor closes the popover.
      await t.tap(plain);
      await t.pump();
      expect(find.text('Workers handling this conversation'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    for (final scale in [1.0, 3.1]) {
      testWidgets('the ended record opens to its whole text at ${scale}x', (
        t,
      ) async {
        t.view.physicalSize = const Size(360, 800);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        const text =
            'Worker w3 of @sage ended: finished after 2h 5m. Notes: the long '
            'note a Worker leaves can run to five hundred characters, so the '
            'row is one line that opens to all of it on a phone.';
        await t.pumpWidget(
          app(
            const SingleChildScrollView(
              child: WorkerEndedRecordRow(
                key: ValueKey('message-m1'),
                time: '10:42',
                content: text,
              ),
            ),
            scale: scale,
          ),
        );
        expect(find.text(text), findsNothing);
        await t.tap(find.byKey(const ValueKey('worker-ended-record-toggle')));
        await t.pump();
        expect(find.text(text), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('in a thread: the typing slot, the list end and the record', (
      t,
    ) async {
      final (w, api) = (await t.runAsync(() => fixture('member')))!;
      addTearDown(w.dispose);
      const WorkerConversationTarget target = (
        channelId: 'c1',
        parentMessageId: 'parent',
        taskId: null,
      );
      api.routes['POST /feature-flags/evaluate'] = (_) => {
        'evaluations': [
          {'key': 'worker_v1', 'enabled': true},
        ],
      };
      api.routes['GET /conversations/worker-state'] = (_) => {
        'states': [wire(channel: 'c1', parent: 'parent')],
      };
      api.routes['GET /channels/threads/followed'] = (_) => {'threads': []};
      api.routes['GET /agents'] = (_) => [
        {'id': _a1, 'name': 'sage', 'displayName': 'Sage', 'status': 'active'},
      ];
      api.routes['GET /servers/s1/members'] = (_) => [];
      api.routes['GET /channels/unread'] = (_) => {'channels': {}};
      w.messageDomain.ledger.switchServer('s1');
      Map<String, dynamic> row(String id, int seq, String channel) => {
        'id': id,
        'channelId': channel,
        'seq': seq,
        'senderId': 'bob',
        'senderType': 'user',
        'senderName': 'Bob',
        'content': '$id body',
        'createdAt': '2026-12-01T10:00:00Z',
      };
      w.messageDomain.state.threadParent = RaftMessage(row('parent', 1, 'c1'));
      w.threadChannelId = 'thread-c1';
      const record = 'Worker w3 of @sage ended: finished after 12m.';
      w.messageDomain.ledger.ingest([
        row('reply', 2, 'thread-c1'),
        {
          ...row('end', 3, 'thread-c1'),
          'messageType': 'system',
          'systemSubtype': 'worker.ended',
          'senderType': 'system',
          'content': record,
        },
      ], expectedGeneration: w.messageDomain.ledger.generation);
      w.messageDomain.visibleIds['thread-c1'] = {'reply', 'end'};
      late final ConversationWorkerStates store;
      await t.runAsync(() async {
        store = ConversationWorkerStates.of(w)
          ..now = () => at(const Duration(minutes: 12));
        await w.services.entityDirectory.preload();
        await Future<void>.delayed(const Duration(milliseconds: 30));
        store.mount(target);
        await Future<void>.delayed(const Duration(milliseconds: 30));
      });
      addTearDown(() => store.unmount(target));
      t.view.physicalSize = const Size(1200, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Scaffold(
            body: RaftConversationSurface(
              role: RaftConversationSurfaceRole.threadTimeline,
              child: RaftChatView(controller: w, thread: true),
            ),
          ),
        ),
      );
      await flush(t);
      expect(find.byKey(const Key('worker-conversation-line')), findsOneWidget);
      expect(
        find.bySemanticsLabel('Worker w3 of @sage is handling this · 12m'),
        findsOneWidget,
      );
      // The list's end makes room for the line, as for typing.
      final listEnd = find.byWidgetPredicate(
        (widget) =>
            widget is SizedBox && widget.height == raftAgentTypingListEnd,
      );
      expect(listEnd, findsOneWidget);
      // The ended record is its own row and opens to its whole text.
      expect(find.text(record), findsNothing);
      await t.tap(find.byKey(const ValueKey('worker-ended-record-toggle')));
      await t.pump();
      expect(find.text(record), findsOneWidget);
      // That agent starts typing: the typing line has the slot.
      AgentTypingStore.of(w.client).receive(
        const RaftEvent('agent:typing', {
          'agentId': _a1,
          'serverId': 's1',
          'channelId': 'c1',
          'parentMessageId': 'parent',
          'callId': 'x',
          'state': 'start',
          'expiresAt': 0,
        }),
      );
      await t.pump();
      expect(find.byKey(const Key('worker-conversation-line')), findsNothing);
      expect(find.text('Sage is typing…'), findsOneWidget);
      expect(listEnd, findsOneWidget);
      await t.pumpWidget(const SizedBox());
      // The thread view's own reads (paced, in the fake zone) answer.
      for (var i = 0; i < 5; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await t.pump(const Duration(milliseconds: 100));
      }
    });

    // Web AuthenticatedThreadPanel `workerConversation`: a task's own
    // conversation is read and keyed by its conversation channel and task,
    // never by a parent message (it has none).
    testWidgets('in a task conversation: read and kept by its task', (t) async {
      final (w, api) = (await t.runAsync(() => fixture('member')))!;
      addTearDown(w.dispose);
      api.routes['POST /feature-flags/evaluate'] = (_) => {
        'evaluations': [
          {'key': 'worker_v1', 'enabled': true},
        ],
      };
      api.routes['GET /conversations/worker-state'] = (o) =>
          o.queryParameters['taskId'] == 'k1'
          ? {
              'states': [
                {...wire(channel: 'task-c1', parent: null), 'taskId': 'k1'},
              ],
            }
          : {'states': []};
      api.routes['GET /channels/threads/followed'] = (_) => {'threads': []};
      api.routes['GET /agents'] = (_) => [
        {'id': _a1, 'name': 'sage', 'displayName': 'Sage', 'status': 'active'},
      ];
      api.routes['GET /servers/s1/members'] = (_) => [];
      api.routes['GET /channels/unread'] = (_) => {'channels': {}};
      w.messageDomain.ledger.switchServer('s1');
      w.threadChannelId = 'task-c1';
      w.messageDomain.state.threadIdentity = const WorkspaceThreadIdentity(
        parentChannelId: 'c1',
        parentMessageId: 'task:k1',
        taskId: 'k1',
      );
      w.messageDomain.state.threadVisit = ThreadVisit.request(
        w.messageDomain,
        'c1',
      );
      w.messageDomain.ledger.ingest([
        {
          'id': 'reply',
          'channelId': 'task-c1',
          'seq': 2,
          'senderId': 'bob',
          'senderType': 'user',
          'senderName': 'Bob',
          'content': 'reply body',
          'createdAt': '2026-12-01T10:00:00Z',
        },
      ], expectedGeneration: w.messageDomain.ledger.generation);
      w.messageDomain.visibleIds['task-c1'] = {'reply'};
      final target = workerConversationOf(w);
      expect(target, (
        channelId: 'task-c1',
        parentMessageId: null,
        taskId: 'k1',
      ));
      late final ConversationWorkerStates store;
      await t.runAsync(() async {
        store = ConversationWorkerStates.of(w)
          ..now = () => at(const Duration(minutes: 12));
        await w.services.entityDirectory.preload();
        await Future<void>.delayed(const Duration(milliseconds: 30));
        store.mount(target!);
        await Future<void>.delayed(const Duration(milliseconds: 30));
      });
      addTearDown(() => store.unmount(target!));
      t.view.physicalSize = const Size(1200, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Scaffold(
            body: RaftConversationSurface(
              role: RaftConversationSurfaceRole.threadTimeline,
              child: RaftChatView(controller: w, thread: true),
            ),
          ),
        ),
      );
      await flush(t);
      final reads = [
        for (final c in api.calls)
          if (c.path == '/conversations/worker-state') c.queryParameters,
      ];
      expect(reads, isNotEmpty);
      expect(reads, everyElement({'channelId': 'task-c1', 'taskId': 'k1'}));
      expect(
        find.bySemanticsLabel('Worker w3 of @sage is handling this · 12m'),
        findsOneWidget,
      );
      // A push for the task (whatever parent it names) moves this line.
      ConversationWorkerStates.of(w).receive(
        RaftEvent('conversation:worker:state', {
          ...wire(channel: 'task-c1', state: 'stalled', parent: 'other'),
          'taskId': 'k1',
          'quietSinceAt': iso(const Duration(minutes: 1)),
        }),
      );
      await t.pump();
      expect(
        find.bySemanticsLabel('Worker w3 of @sage · no activity for 11m'),
        findsOneWidget,
      );
      // Another task in the same channel is not this one's.
      ConversationWorkerStates.of(w).receive(
        RaftEvent('conversation:worker:state', {
          ...wire(channel: 'task-c1', state: 'none', parent: null),
          'taskId': 'k2',
        }),
      );
      await t.pump();
      expect(find.byKey(const Key('worker-conversation-line')), findsOneWidget);
      // That agent types in the task conversation (server
      // agentTypingTaskTarget: the conversation channel, no root message;
      // Web `typingChannelId`): the typing line has the slot, then gives it
      // back.
      void typing(String state) => AgentTypingStore.of(w.client).receive(
        RaftEvent('agent:typing', {
          'agentId': _a1,
          'serverId': 's1',
          'channelId': 'task-c1',
          'parentMessageId': null,
          'taskId': 'k1',
          'callId': 'task-call',
          'state': state,
          'expiresAt': 0,
        }),
      );
      typing('start');
      await t.pump();
      expect(find.byKey(const Key('worker-conversation-line')), findsNothing);
      expect(find.text('Sage is typing…'), findsOneWidget);
      typing('end');
      await t.pump();
      expect(find.text('Sage is typing…'), findsNothing);
      expect(find.byKey(const Key('worker-conversation-line')), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      for (var i = 0; i < 5; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await t.pump(const Duration(milliseconds: 100));
      }
    });

    test('a worker.ended system message is the ended record', () {
      expect(
        isWorkerEndedRecord(
          RaftMessage({
            'id': 'm1',
            'channelId': _c,
            'messageType': 'system',
            'systemSubtype': 'worker.ended',
          }),
        ),
        isTrue,
      );
      expect(
        isWorkerEndedRecord(
          RaftMessage({'id': 'm1', 'channelId': _c, 'messageType': 'system'}),
        ),
        isFalse,
      );
    });
  });
}
