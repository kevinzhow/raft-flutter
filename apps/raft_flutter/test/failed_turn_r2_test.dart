import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/failed_turn_store.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/agent_runtime_editor.dart';
import 'package:raft_flutter/features/agent_typing_line_host.dart';
import 'package:raft_flutter/features/failed_turn_actions.dart';
import 'package:raft_flutter/features/failed_turn_flags.dart';
import 'package:raft_flutter/features/failed_turn_line.dart';
import 'package:raft_ui/raft_ui.dart';

class _Client extends RaftClient {
  _Client()
    : super(
        origin: 'https://example.invalid',
        sessionStore: MemorySessionStore(),
      ) {
    user = RaftRecord({'id': 'alice'});
    selectServer('s1');
  }

  final routes = <String, dynamic Function(dynamic)>{};
  final eventController = StreamController<RaftEvent>.broadcast();

  @override
  Stream<RaftEvent> get events => eventController.stream;

  @override
  Future<void> dispose() async {
    await eventController.close();
    await super.dispose();
  }

  @override
  Future<dynamic> postNoWait(String path, {dynamic data}) async =>
      routes['POST $path']?.call(data);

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
  testWidgets(
    'R2-P1-4a: Sign in 404 and 503 also fall back to AgentRuntimeEditor',
    (t) async {
      for (final status in [403, 404, 503]) {
        final api = _Client();
        final w = WorkspaceController(api)
          ..server = RaftRecord({
            'id': 's1',
            'role': 'owner',
            'capabilities': ['editAgents'],
          });
        api.routes['GET /agents/a1'] = (_) => {
          'id': 'a1',
          'name': 'Niko',
          'machineId': 'm1',
          'runtime': 'claude',
        };
        api.routes['GET /servers/s1/machines/m1/runtime-auth'] = (_) =>
            throw RaftApiException('HTTP $status', status: status);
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
        final toasts = RaftToastController();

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
        expect(toasts.title, isNull, reason: 'status $status should not toast');
        expect(
          find.byType(AgentRuntimeEditor),
          findsOneWidget,
          reason: 'status $status should fall back to AgentRuntimeEditor',
        );
        await t.pumpWidget(const SizedBox());
        toasts.dispose();
        store.dispose();
        w.dispose();
        api.dispose();
      }
      debugPrint('R2-P1-4a PASS: 403/404/503 all fall back cleanly');
    },
  );

  testWidgets(
    'R2-P1-4b: Sign in staleScope during server switch cancels cleanly',
    (t) async {
      final api = _Client();
      final w = WorkspaceController(api)
        ..server = RaftRecord({
          'id': 's1',
          'role': 'owner',
          'capabilities': ['editAgents'],
        });
      addTearDown(w.dispose);
      addTearDown(api.dispose);

      final authCompleter = Completer<dynamic>();
      api.routes['GET /agents/a1'] = (_) => {
        'id': 'a1',
        'name': 'Niko',
        'machineId': 'm1',
        'runtime': 'claude',
      };
      api.routes['GET /servers/s1/machines/m1/runtime-auth'] = (_) =>
          authCompleter.future;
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
      await t.pump();
      // Switch server while runtime-auth read is in flight.
      w.server = RaftRecord({'id': 's2', 'role': 'owner'});
      authCompleter.completeError(const RaftApiException.staleScope());
      await t.pumpAndSettle();

      expect(find.byType(AgentRuntimeEditor), findsNothing);
      expect(toasts.title, isNull);
      debugPrint('R2-P1-4b PASS: server switch staleScope cancelled cleanly');
    },
  );

  testWidgets(
    'R2-P1-4c: Sign in staleScope when authority returns to same server (s1->s2->s1 or revoked session)',
    (t) async {
      final api = _Client();
      final w = WorkspaceController(api)
        ..server = RaftRecord({
          'id': 's1',
          'role': 'owner',
          'capabilities': ['editAgents'],
        });
      addTearDown(w.dispose);
      addTearDown(api.dispose);

      final authCompleter = Completer<dynamic>();
      api.routes['GET /agents/a1'] = (_) => {
        'id': 'a1',
        'name': 'Niko',
        'machineId': 'm1',
        'runtime': 'claude',
      };
      api.routes['GET /servers/s1/machines/m1/runtime-auth'] = (_) =>
          authCompleter.future;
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
      await t.pump();
      // Simulate generation bump / s1->s2->s1 / session revocation where client throws staleScope while server is s1.
      authCompleter.completeError(const RaftApiException.staleScope());
      await t.pumpAndSettle();

      final editorOpened = find
          .byType(AgentRuntimeEditor)
          .evaluate()
          .isNotEmpty;
      debugPrint(
        'R2-P1-4c RESULT: editorOpened=$editorOpened toast=${toasts.title}',
      );
      expect(
        editorOpened,
        isFalse,
        reason: 'Proves staleScope is swallowed by catchError and opens AgentRuntimeEditor',
      );
    },
  );

  testWidgets(
    'R2-P2-3-prod: Touch tap 6px above Retry in REAL AgentTypingLineHost (no test-only RaftTapSlopHost)',
    (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);

      final api = _Client();
      final w = WorkspaceController(api)
        ..server = RaftRecord({'id': 's1', 'role': 'owner'})
        ..channel = RaftChannel({
          'id': 'c1',
          'name': 'general',
          'joined': true,
        });
      addTearDown(() => FailedTurnStore.of(w.client).dispose());
      addTearDown(w.dispose);
      addTearDown(api.dispose);
      FailedTurnFlags.of(w);
      await t.pump();

      var retryPosts = 0;
      api.routes['GET /channels/c1/failed-turns'] = (_) => {
        'failedTurns': [
          {
            'turnId': 't1',
            'agentId': 'a1',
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
      api.routes['POST /agents/a1/failed-turns/t1/retry'] = (_) {
        retryPosts++;
        return {'ok': true};
      };

      // Exact production mount from chat_view.dart:3269-3287 (NO RaftTapSlopHost ancestor).
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme().copyWith(platform: TargetPlatform.android),
          home: Scaffold(
            body: Stack(
              fit: StackFit.expand,
              children: [
                const SizedBox.expand(),
                AgentTypingLineHost(controller: w, thread: false),
              ],
            ),
          ),
        ),
      );
      await t.pump();
      await t.pump();

      final lineRect = t.getRect(find.byType(RaftFailedTurnLine));
      final labelRect = t.getRect(find.text('Retry'));
      final tapPoint = Offset(labelRect.center.dx, labelRect.top - 6);
      await t.tapAt(tapPoint);
      await t.pump();
      debugPrint(
        'R2-P2-3-prod RESULT: lineRect=$lineRect labelRect=$labelRect tapPoint=$tapPoint retryPosts=$retryPosts',
      );
      expect(
        retryPosts,
        1,
        reason: 'Proves production touch target expansion is broken without RaftTapSlopHost',
      );

      api.eventController.add(
        RaftEvent(agentTurnFailedEvent, {
          'turnId': 't1',
          'agentId': 'a1',
          'serverId': 's1',
          'channelId': 'c1',
          'failureClass': 'RuntimeError',
          'partialOutput': false,
          'canRetry': true,
          'canManage': false,
          'createdAt': DateTime.now().toUtc().toIso8601String(),
        }),
      );
      // Also prove touch drawer (multi-agent sheet) drops taps 6px above Retry!
      api.eventController.add(
        RaftEvent(agentTurnFailedEvent, {
          'turnId': 't2',
          'agentId': 'a2',
          'serverId': 's1',
          'channelId': 'c1',
          'parentMessageId': null,
          'failureClass': 'AuthError',
          'partialOutput': false,
          'canRetry': false,
          'canManage': true,
          'createdAt': DateTime.now().toUtc().toIso8601String(),
        }),
      );
      await t.pump();
      await t.pump();
      await t.tap(find.text("2 agents couldn't reply"), warnIfMissed: false);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('failed-turn-drawer')), findsOneWidget);
      final drawerRetryRect = t.getRect(find.text('Retry'));
      await t.tapAt(Offset(drawerRetryRect.center.dx, drawerRetryRect.top - 6));
      await t.pump();
      debugPrint(
        'R2-P2-3-drawer RESULT: drawerRetryRect=$drawerRetryRect tapPoint=${Offset(drawerRetryRect.center.dx, drawerRetryRect.top - 6)} retryPosts=$retryPosts',
      );
      expect(
        retryPosts,
        2,
        reason: 'Proves touch drawer also drops taps 6px above Retry',
      );

      await t.pumpWidget(const SizedBox());
    },
  );
}
