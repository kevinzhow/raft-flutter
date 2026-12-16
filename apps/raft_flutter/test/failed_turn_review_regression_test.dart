import 'package:raft_flutter/features/failed_turn_copy.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/failed_turn_store.dart';
import 'package:raft_flutter/data/thread_visit.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/agent_runtime_editor.dart';
import 'package:raft_flutter/features/agent_typing_line_host.dart';
import 'package:raft_flutter/features/composer_directory.dart'
    show rememberChannelRoster;
import 'package:raft_flutter/features/failed_turn_actions.dart';
import 'package:raft_flutter/features/failed_turn_flags.dart';
import 'package:raft_flutter/features/failed_turn_line.dart';
import 'package:raft_ui/raft_ui.dart';

class _ReproClient extends RaftClient {
  _ReproClient()
    : super(
        origin: 'https://example.invalid',
        sessionStore: MemorySessionStore(),
      ) {
    user = RaftRecord({'id': 'alice'});
    selectServer('s1');
  }

  final routes = <String, dynamic Function(dynamic)>{};

  @override
  Future<dynamic> post(String path, {dynamic data}) async {
    if (path == '/feature-flags/evaluate') {
      return {
        'evaluations': [
          {'key': 'failed_turn_notice', 'enabled': true},
          {'key': 'quota_reset_auto_resume_v0', 'enabled': false},
        ],
      };
    }
    return routes['POST $path']?.call(data);
  }

  @override
  Future<dynamic> get(String path, {Map<String, dynamic>? query}) async {
    final handler = routes['GET $path'];
    if (handler == null) return null;
    return handler(query);
  }
}

FailedTurnNotice _notice(
  FailedTurnClass type, {
  String id = 'a1',
  String channelId = 'c1',
  bool retry = false,
  bool manager = false,
  FailedTurnAuthKind? auth,
}) => FailedTurnNotice(
  turnId: 'turn-$id',
  agentId: id,
  serverId: 's1',
  channelId: channelId,
  parentMessageId: null,
  failureClass: type,
  resetsAt: null,
  partialOutput: false,
  canRetry: retry,
  canManage: manager,
  managerDisplayName: null,
  providerName: 'OpenAI',
  runtimeName: 'Claude Code',
  authKind: auth,
  createdAt: DateTime.utc(2026, 12, 16),
);

FailedTurnRow _row(FailedTurnNotice n, {String name = 'Niko'}) => FailedTurnRow(
  notice: n,
  agent: RaftWorkingAgent(
    id: n.agentId,
    name: name,
    text: '',
    avatar: const SizedBox(width: 16, height: 16),
  ),
);

void main() {
  testWidgets('missing agent directory entries retain the notice and Retry', (
    t,
  ) async {
    final api = _ReproClient();
    final w = WorkspaceController(api)
      ..server = RaftRecord({'id': 's1', 'role': 'guest'})
      ..channel = RaftChannel({'id': 'c1', 'name': 'general', 'joined': true});
    addTearDown(w.dispose);
    addTearDown(api.dispose);
    FailedTurnFlags.of(w);
    await t.pump();

    api.routes['GET /channels/c1/failed-turns'] = (_) => {
      'failedTurns': [
        {
          'turnId': 't1',
          'agentId': 'a-deleted-or-guest-hidden',
          'serverId': 's1',
          'channelId': 'c1',
          'parentMessageId': null,
          'failureClass': 'RuntimeError',
          'partialOutput': false,
          'canRetry': true,
          'canManage': false,
          'createdAt': DateTime.now().toUtc().toIso8601String(),
        },
      ],
    };

    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(body: AgentTypingLineHost(controller: w, thread: false)),
      ),
    );
    await t.pump();
    await t.pump();

    // Store holds the live notice...
    final held = FailedTurnStore.of(w.client)
        .notices((channelId: 'c1', parentMessageId: null));
    expect(held, hasLength(1));

    // ...yet PR #973 drops it completely instead of falling back to "Agent" (Web conversationFailedTurnState.ts:473-478).
    expect(find.byType(FailedTurnLine), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    await t.pumpWidget(const SizedBox());
    FailedTurnStore.of(w.client).dispose();
  });

  testWidgets(
    'joint-channel task notices survive a missing conversation roster',
    (t) async {
      final api = _ReproClient();
      final sourceChannel = RaftChannel({
        'id': 'c-parent',
        'name': 'joint-proj',
        'type': 'joint',
        'joined': true,
      });
      final w = WorkspaceController(api)
        ..server = RaftRecord({'id': 's1', 'role': 'owner'})
        ..channel = sourceChannel;
      w.channels = [sourceChannel];
      addTearDown(w.dispose);
      addTearDown(api.dispose);
      FailedTurnFlags.of(w);
      await t.pump();

      // Cache the parent channel's roster (including remote agent).
      rememberChannelRoster(
        w,
        sourceChannel,
        humans: const [],
        agents: const [
          {'id': 'remote-a1', 'name': 'Kirby', 'displayName': 'Kirby'},
        ],
      );

      // Open task conversation whose hidden channel id is task-conv-1, sourced from c-parent.
      w.threadChannelId = 'task-conv-1';
      w.messageDomain.state.threadIdentity = const WorkspaceThreadIdentity(
        parentChannelId: 'c-parent',
        parentMessageId: 'task:task-1',
        taskId: 'task-1',
      );
      w.messageDomain.state.threadVisit = ThreadVisit.request(
        w.messageDomain,
        'c-parent',
      );

      api.routes['GET /channels/task-conv-1/failed-turns'] = (_) => {
        'failedTurns': [
          {
            'turnId': 't-task',
            'agentId': 'remote-a1',
            'serverId': 's2',
            'channelId': 'task-conv-1',
            'parentMessageId': null,
            'failureClass': 'manager_action_required',
            'partialOutput': false,
            'canRetry': false,
            'canManage': false,
            'createdAt': DateTime.now().toUtc().toIso8601String(),
          },
        ],
      };

      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Scaffold(
            body: AgentTypingLineHost(controller: w, thread: true),
          ),
        ),
      );
      await t.pump();
      await t.pump();

      // Store watched task-conv-1 and received the notice...
      expect(
        FailedTurnStore.of(w.client)
            .notices((channelId: 'task-conv-1', parentMessageId: null)),
        hasLength(1),
      );
      // ...but failed_turn_host looked up cachedChannelRoster(w, 'task-conv-1') instead of sourceChannel, dropping it!
      expect(find.byType(FailedTurnLine), findsOneWidget);

      await t.pumpWidget(const SizedBox());
      FailedTurnStore.of(w.client).dispose();
    },
  );

  testWidgets(
    'Sign in opens runtime settings when runtime auth read returns 403',
    (t) async {
      final api = _ReproClient();
      final w = WorkspaceController(api)
        ..server = RaftRecord({
          'id': 's1',
          'role': 'owner',
          'capabilities': ['editAgents'],
        });
      addTearDown(w.dispose);
      addTearDown(api.dispose);

      api.routes['GET /agents/a1'] = (_) => {
        'id': 'a1',
        'name': 'Niko',
        'machineId': 'm1',
        'runtime': 'claude',
      };
      api.routes['GET /servers/s1/machines/m1/runtime-auth'] = (_) =>
          throw const RaftApiException('Forbidden', status: 403);
      api.routes['GET /agents/a1/runtime-options'] = (_) => {'options': []};

      final n = _notice(
        FailedTurnClass.auth,
        manager: true,
        auth: FailedTurnAuthKind.machineSignIn,
      );
      final store = FailedTurnStore(
        events: const Stream.empty(),
        readNotices: (_) async => [n],
        readDetail: (_, _) async => null,
        sendRetry: (_) async {},
      );
      addTearDown(store.dispose);

      final toasts = RaftToastController();
      addTearDown(toasts.dispose);

      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          builder: (c, child) =>
              RaftToastHost(controller: toasts, child: child!),
          home: Scaffold(
            body: Builder(
              builder: (context) => FailedTurnLine(
                rows: [_row(n)],
                onAction: (r, a) =>
                    unawaited(runFailedTurnAction(context, w, store, r, a)),
              ),
            ),
          ),
        ),
      );

      await t.tap(find.text('Sign in'));
      await t.pumpAndSettle();

      expect(toasts.title, isNull);
      expect(find.byType(AgentRuntimeEditor), findsOneWidget);
      toasts.clear();
    },
  );

  for (final creatorAction in [
    FailedTurnAction.changeModel,
    FailedTurnAction.openSettings,
    FailedTurnAction.signIn,
  ]) {
    testWidgets(
      'creator from fetched agent opens $creatorAction without directory ownership',
      (t) async {
        final api = _ReproClient();
        final w = WorkspaceController(api)
          ..server = RaftRecord({
            'id': 's1',
            'role': 'member',
            'capabilities': <String>[],
          });
        addTearDown(w.dispose);
        addTearDown(api.dispose);

        var agentFetches = 0;
        api.routes['GET /agents/a1'] = (_) {
          agentFetches++;
          return {
            'id': 'a1',
            'name': 'Niko',
            'machineId': 'm1',
            'runtime': 'claude',
            'creatorType': 'user',
            'creatorId': 'alice',
          };
        };
        api.routes['GET /agents/a1/runtime-options'] = (_) => {'options': []};

        final n = _notice(FailedTurnClass.modelConfig, manager: true);
        final store = FailedTurnStore(
          events: const Stream.empty(),
          readNotices: (_) async => [n],
          readDetail: (_, _) async => null,
          sendRetry: (_) async {},
        );
        addTearDown(store.dispose);

        final toasts = RaftToastController();
        addTearDown(toasts.dispose);

        await t.pumpWidget(
          MaterialApp(
            theme: raftTheme(),
            builder: (c, child) =>
                RaftToastHost(controller: toasts, child: child!),
            home: Scaffold(
              body: Builder(
                builder: (context) => FailedTurnLine(
                  rows: [_row(n)],
                  onAction: (r, a) => unawaited(
                    runFailedTurnAction(context, w, store, r, creatorAction),
                  ),
                ),
              ),
            ),
          ),
        );

        await t.tap(find.text('Change model'));
        await t.pumpAndSettle();

        expect(agentFetches, 1);
        expect(find.byType(AgentRuntimeEditor), findsOneWidget);
        expect(toasts.title, isNull);
      },
    );
  }
  testWidgets(
    'unmounting the touch drawer host during a store notification closes safely',
    (t) async {
      final a = _notice(FailedTurnClass.runtime, id: 'a1', retry: true);
      final b = _notice(FailedTurnClass.auth, id: 'a2', manager: true);
      final events = StreamController<RaftEvent>.broadcast(sync: true);
      final store = FailedTurnStore(
        events: events.stream,
        readNotices: (_) async => [a, b],
        readDetail: (_, _) async => null,
        sendRetry: (_) async {},
      );
      final stop = store.watch((channelId: 'c1', parentMessageId: null));
      addTearDown(stop);
      addTearDown(store.dispose);
      addTearDown(events.close);
      await t.pump();

      List<FailedTurnRow> readRows() => [
        for (final held in store.notices((
          channelId: 'c1',
          parentMessageId: null,
        )))
          _row(held.notice, name: held.notice.agentId),
      ];

      var showHost = true;
      late StateSetter setHostState;

      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme().copyWith(platform: TargetPlatform.android),
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                setHostState = setState;
                if (!showHost) return const SizedBox();
                return Align(
                  alignment: Alignment.bottomLeft,
                  child: FailedTurnLine(
                    rows: readRows(),
                    changes: store,
                    readRows: readRows,
                    onAction: (_, _) {},
                  ),
                );
              },
            ),
          ),
        ),
      );

      await t.tap(find.text("2 agents couldn't reply"));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('failed-turn-drawer')), findsOneWidget);

      setHostState(() => showHost = false);
      events.add(
        RaftEvent(agentTurnFailedEvent, {
          'turnId': 'turn-a1',
          'agentId': 'a1',
          'serverId': 's1',
          'channelId': 'c1',
          'parentMessageId': null,
          'failureClass': 'TimeoutError',
          'partialOutput': false,
          'canRetry': true,
          'canManage': false,
          'createdAt': DateTime.utc(2026, 12, 16, 0, 1).toIso8601String(),
        }),
      );
      await t.pump();

      final err = t.takeException();
      debugPrint('REPRO-5 exception: $err');
      expect(err, isNull);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('failed-turn-drawer')), findsNothing);
    },
  );
}
