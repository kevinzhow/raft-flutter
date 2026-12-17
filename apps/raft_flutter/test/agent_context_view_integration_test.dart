import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/workspace/workspace_object_routing.dart';
import 'package:raft_flutter/data/device_preferences.dart';
import 'package:raft_flutter/data/raft_location.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/data/workspace_entity_directory.dart';
import 'package:raft_flutter/features/agent_context_view_host.dart';
import 'package:raft_flutter/features/agent_context_view_store.dart';
import 'package:raft_flutter/features/channel_side_area.dart';
import 'package:raft_flutter/features/channel_side_cards.dart';
import 'package:raft_flutter/features/channel_side_flags.dart';
import 'package:raft_flutter/features/channel_side_store.dart';
import 'package:raft_flutter/features/guest_shell.dart';
import 'package:raft_flutter/features/message_context_menu_sections.dart';
import 'package:raft_flutter/features/message_menu_targets.dart';
import 'package:raft_flutter/features/message_mutation.dart'
    show MessageEditDeleteFlag;
import 'package:raft_ui/raft_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'flutter_test_config.dart' show leakDebt;
import 'message_presentation_test.dart' show MessageAdapter, fixture;
import 'support/close_support.dart'
    show closePlatform, frames, mountWorkspace, pressEscape, systemBack;

Map<String, dynamic> _availableStatusJson({
  String runtime = 'claude',
  String computerId = 'comp-1',
  String computerName = 'K8-Plus',
}) => {
  'state': 'available',
  'runtime': runtime,
  'computer': {'id': computerId, 'name': computerName},
  'computerOwner': {'id': 'alice', 'name': 'Alice'},
  'retainedSince': '2026-11-01T00:00:00Z',
  'retentionDays': 30,
};

Map<String, dynamic> _unavailableStatusJson({
  required String reason,
  String runtime = 'claude',
}) => {
  'state': 'unavailable',
  'reason': reason,
  'runtime': runtime,
  'computer': {'id': 'comp-1', 'name': 'K8-Plus'},
  'computerOwner': {'id': 'alice', 'name': 'Alice'},
  'retainedSince': '2026-11-01T00:00:00Z',
  'retentionDays': 30,
};

Map<String, dynamic> _okContextJson({
  String messageId = 'msg-1',
  String? verification = 'verified',
}) => {
  'ok': true,
  'context': {
    'runtime': 'claude',
    'model': 'claude-sonnet-4-6',
    'sessionId': 'sess-1',
    'requestAt': '2026-12-09T07:00:00Z',
    'messageId': messageId,
    'tokens': {'input': 1200, 'cacheRead': 400, 'total': 1600},
    'system': [
      {'text': 'You are Kirby.'},
    ],
    'tools': [
      {
        'name': 'raft_send',
        'description': 'Send a message',
        'inputSchema': {'type': 'object'},
      },
    ],
    'messages': [
      {
        'role': 'user',
        'parts': [
          {'kind': 'text', 'text': 'Hello Kirby'},
        ],
      },
      {
        'role': 'assistant',
        'parts': [
          {
            'kind': 'tool_use',
            'toolName': 'raft_send',
            'toolUseId': 'tu-1',
            'input': {'text': 'Hi there!'},
          },
        ],
      },
    ],
    'compaction': {'happened': false},
    'trigger': {'messageIndex': 1, 'partIndex': 0, 'toolUseId': 'tu-1'},
    'redactions': <String, dynamic>{},
    'source': {'kind': 'native', 'format': 'claude_jsonl', 'version': '1'},
    'verification': ?verification,
  },
};

Map<String, dynamic> _newerFormatFailureJson({
  String computerId = 'comp-1',
  String computerName = 'K8-Plus',
}) => {
  'ok': false,
  'reason': 'newer_session_format',
  'computer': {'id': computerId, 'name': computerName},
  'computerOwner': {'id': 'alice', 'name': 'Alice'},
};

RaftMessage _agentMessage({
  String id = 'msg-1',
  String agentId = 'agent-kirby',
  String channelId = 'c1',
}) => RaftMessage({
  'id': id,
  'channelId': channelId,
  'senderType': 'agent',
  'senderId': agentId,
  'senderDisplayName': 'Kirby',
  'senderAvatarUrl': 'pixel:robot',
  'content': 'Started the rollout; screenshots next.',
  'createdAt': '2026-12-09T07:05:00Z',
});

RaftMessage _humanMessage({String id = 'msg-h1', String channelId = 'c1'}) =>
    RaftMessage({
      'id': id,
      'channelId': channelId,
      'senderType': 'user',
      'senderId': 'alice',
      'senderDisplayName': 'Alice',
      'content': 'Looks good!',
      'createdAt': '2026-12-09T07:04:00Z',
    });

OpenAgentContextView _sampleView({
  String agentId = 'agent-kirby',
  String messageId = 'msg-1',
  String hostChannelId = 'c1',
}) => OpenAgentContextView(
  agentId: agentId,
  messageId: messageId,
  agentName: 'Kirby',
  agentAvatarUrl: 'pixel:robot',
  content: 'Started the rollout; screenshots next.',
  createdAt: '2026-12-09T07:05:00Z',
  conversationId: hostChannelId,
  hostChannelId: hostChannelId,
  channelLabel: 'test',
);

Future<(WorkspaceController, MessageAdapter)> _setupWorkspace(
  WidgetTester t, {
  String role = 'owner',
  Size size = const Size(1400, 900),
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);

  DevicePreferences.reset();
  SharedPreferences.setMockInitialValues({});
  await t.runAsync(() async {
    DevicePreferences.adopt(await SharedPreferences.getInstance());
  });
  addTearDown(DevicePreferences.reset);

  final (w, transport) = (await t.runAsync(() => fixture(role)))!;
  addTearDown(w.dispose);

  transport.routes['PATCH /servers/s1/sidebar-order'] = (_) => {};
  transport.routes['GET /servers/s1/machines'] = (_) => {'machines': []};
  transport.routes['GET /agents/agent-kirby/context-views'] = (_) => {
    'views': [],
  };

  w.navigation.bind(
    'agent-context-view-test',
    RaftLocation.at(serverSlug: 's1', route: RaftRoute.channel, entityId: 'c1'),
  );
  await t.runAsync(() async {
    ChannelSideFlags.of(w);
    // With the debug tabs gate on, the shell mount's rollout asks too.
    if (WorkspaceObjectRouting.developerGate) WorkspaceObjectRouting.of(w);
    // The message menu reads the edit/delete flag as it opens.
    MessageEditDeleteFlag.of(w);
    await Future<void>.delayed(const Duration(milliseconds: 20));
  });
  return (w, transport);
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await t.pump(const Duration(milliseconds: 20));
  }
}

void main() {
  leakDebt(const []);

  group('MessageMenuTargets.of viewContext eligibility', () {
    testWidgets('returns null for human messages', (t) async {
      final (w, _) = await _setupWorkspace(t);
      MessageMenuTargets? captured;
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Builder(
            builder: (context) {
              captured = MessageMenuTargets.of(
                context,
                w,
                _humanMessage(),
                threadPanel: false,
                parentTile: false,
                summary: null,
                active: true,
              );
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(captured!.viewContext, isNull);
    });

    testWidgets('populates viewContext for agent message in normal channel', (
      t,
    ) async {
      final (w, _) = await _setupWorkspace(t);
      MessageMenuTargets? captured;
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Builder(
            builder: (context) {
              captured = MessageMenuTargets.of(
                context,
                w,
                _agentMessage(),
                threadPanel: false,
                parentTile: false,
                summary: null,
                active: true,
              );
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      final view = captured!.viewContext;
      expect(view, isNotNull);
      expect(view!.agentId, 'agent-kirby');
      expect(view.messageId, 'msg-1');
      expect(view.agentName, 'Kirby');
      expect(view.agentAvatarUrl, 'pixel:robot');
      expect(view.hostChannelId, 'c1');
      expect(view.conversationId, 'c1');
      expect(view.channelLabel, 'test');
      expect(view.isLounge, isFalse);
    });

    testWidgets('populates Lounge channelLabel and isLounge flag', (t) async {
      final (w, _) = await _setupWorkspace(t);
      w.channel = RaftChannel({
        'id': 'c-lounge',
        'name': 'kirby-lounge',
        'type': 'channel',
        'loungeAgentId': 'agent-kirby',
        'joined': true,
      });
      w.channels = [w.channel!];
      MessageMenuTargets? captured;
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Builder(
            builder: (context) {
              captured = MessageMenuTargets.of(
                context,
                w,
                _agentMessage(channelId: 'c-lounge'),
                threadPanel: false,
                parentTile: false,
                summary: null,
                active: true,
              );
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      final view = captured!.viewContext;
      expect(view, isNotNull);
      expect(view!.isLounge, isTrue);
      expect(view.channelLabel, "kirby's Lounge");
      expect(view.hostChannelId, 'c-lounge');
    });

    testWidgets('returns null for agent message in joint channel', (t) async {
      final (w, _) = await _setupWorkspace(t);
      w.channel = RaftChannel({
        'id': 'c-joint',
        'name': 'shared-room',
        'type': 'joint',
        'joined': true,
      });
      w.channels = [w.channel!];
      MessageMenuTargets? captured;
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Builder(
            builder: (context) {
              captured = MessageMenuTargets.of(
                context,
                w,
                _agentMessage(channelId: 'c-joint'),
                threadPanel: false,
                parentTile: false,
                summary: null,
                active: true,
              );
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(captured!.viewContext, isNull);
    });

    testWidgets(
      'uses parent channel as hostChannelId for thread panel replies',
      (t) async {
        final (w, _) = await _setupWorkspace(t);
        w.messageDomain.state.threadChannelId = 't-99';
        MessageMenuTargets? captured;
        await t.pumpWidget(
          MaterialApp(
            theme: raftTheme(),
            home: Builder(
              builder: (context) {
                captured = MessageMenuTargets.of(
                  context,
                  w,
                  _agentMessage(id: 'msg-reply', channelId: 't-99'),
                  threadPanel: true,
                  parentTile: false,
                  summary: null,
                  active: true,
                );
                return const SizedBox.shrink();
              },
            ),
          ),
        );
        final view = captured!.viewContext;
        expect(view, isNotNull);
        expect(view!.hostChannelId, 'c1');
        expect(view.conversationId, 't-99');
      },
    );
  });

  group('messageContextMenu View context probe', () {
    Future<List<String>> pumpMenu(
      WidgetTester t,
      WorkspaceController w,
      RaftMessage message,
    ) async {
      final picked = <String>[];
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Scaffold(
            body: Builder(
              builder: (context) {
                final targets = MessageMenuTargets.of(
                  context,
                  w,
                  message,
                  threadPanel: false,
                  parentTile: false,
                  summary: null,
                  active: true,
                );
                return messageContextMenu(
                  context,
                  w,
                  pick: picked.add,
                  onReact: null,
                  taskItems: false,
                  task: null,
                  translate: null,
                  select: false,
                  thread: false,
                  saved: false,
                  quote: false,
                  follow: null,
                  targets: targets,
                );
              },
            ),
          ),
        ),
      );
      return picked;
    }

    testWidgets('stays hidden while pending and shows View context on 200', (
      t,
    ) async {
      final (w, transport) = await _setupWorkspace(t);
      final gate = Completer<Map<String, dynamic>>();
      transport.routes['GET /agents/agent-kirby/context-view/status'] = (_) =>
          gate.future;

      await pumpMenu(t, w, _agentMessage());
      await t.pump();
      expect(
        find.byKey(const ValueKey('message-menu-view-context')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('message-menu-view-context-retry')),
        findsNothing,
      );

      gate.complete(_availableStatusJson());
      await _settle(t);

      expect(
        find.byKey(const ValueKey('message-menu-view-context')),
        findsOneWidget,
      );
      expect(find.text('View context'), findsOneWidget);
    });

    testWidgets('stays hidden on 404 (Gone)', (t) async {
      final (w, transport) = await _setupWorkspace(t);
      transport.routes['GET /agents/agent-kirby/context-view/status'] = (_) =>
          (404, {'error': 'Not found'});

      await pumpMenu(t, w, _agentMessage());
      await _settle(t);

      expect(
        find.byKey(const ValueKey('message-menu-view-context')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('message-menu-view-context-retry')),
        findsNothing,
      );
    });

    testWidgets('stays hidden on unsupported_runtime', (t) async {
      final (w, transport) = await _setupWorkspace(t);
      transport.routes['GET /agents/agent-kirby/context-view/status'] = (_) =>
          _unavailableStatusJson(reason: 'unsupported_runtime');

      await pumpMenu(t, w, _agentMessage());
      await _settle(t);

      expect(
        find.byKey(const ValueKey('message-menu-view-context')),
        findsNothing,
      );
    });

    testWidgets('shows View context when agent is offline', (t) async {
      final (w, transport) = await _setupWorkspace(t);
      transport.routes['GET /agents/agent-kirby/context-view/status'] = (_) =>
          _unavailableStatusJson(reason: 'offline');

      await pumpMenu(t, w, _agentMessage());
      await _settle(t);

      expect(
        find.byKey(const ValueKey('message-menu-view-context')),
        findsOneWidget,
      );
    });

    testWidgets('shows Retry view context on 500 and retries cleanly', (
      t,
    ) async {
      final (w, transport) = await _setupWorkspace(t);
      var attempts = 0;
      final retryGate = Completer<Map<String, dynamic>>();
      transport.routes['GET /agents/agent-kirby/context-view/status'] = (_) {
        attempts++;
        if (attempts == 1) {
          return (500, {'error': 'Internal error'});
        }
        return retryGate.future;
      };

      final picked = await pumpMenu(t, w, _agentMessage());
      await _settle(t);

      final retryFinder = find.byKey(
        const ValueKey('message-menu-view-context-retry'),
      );
      expect(retryFinder, findsOneWidget);
      expect(find.text('Retry view context'), findsOneWidget);

      await t.tap(retryFinder);
      await t.pump();
      // Retry stays inside the menu without invoking `pick`.
      expect(picked, isEmpty);
      expect(
        AgentContextViewStore.of(w).isStatusPending('agent-kirby'),
        isTrue,
      );
      await _settle(t);
      expect(attempts, 2);

      // While retrying, the item remains mounted, disabled, and shows a spinner.
      expect(retryFinder, findsOneWidget);
      expect(
        find.descendant(of: retryFinder, matching: find.byType(RaftSpinner)),
        findsOneWidget,
      );
      await t.tap(retryFinder);
      await _settle(t);
      expect(attempts, 2);

      retryGate.complete(_availableStatusJson());
      await _settle(t);

      expect(retryFinder, findsNothing);
      expect(
        find.byKey(const ValueKey('message-menu-view-context')),
        findsOneWidget,
      );
    });

    testWidgets('tapping View context runs openFor on AgentContextViewStore', (
      t,
    ) async {
      final (w, transport) = await _setupWorkspace(t);
      transport.routes['GET /agents/agent-kirby/context-view/status'] = (_) =>
          _availableStatusJson();
      transport.routes['GET /agents/agent-kirby/messages/msg-1/context'] = (
        _,
      ) => _okContextJson();

      final message = _agentMessage();
      MessageMenuTargets? capturedTargets;
      String? pickedChoice;

      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Scaffold(
            body: Builder(
              builder: (context) {
                capturedTargets = MessageMenuTargets.of(
                  context,
                  w,
                  message,
                  threadPanel: false,
                  parentTile: false,
                  summary: null,
                  active: true,
                );
                return messageContextMenu(
                  context,
                  w,
                  pick: (choice) => pickedChoice = choice,
                  onReact: null,
                  taskItems: false,
                  task: null,
                  translate: null,
                  select: false,
                  thread: false,
                  saved: false,
                  quote: false,
                  follow: null,
                  targets: capturedTargets!,
                );
              },
            ),
          ),
        ),
      );
      await _settle(t);

      await t.tap(find.byKey(const ValueKey('message-menu-view-context')));
      await t.pump();
      expect(pickedChoice, 'view-context');

      final element = t.element(find.byType(Scaffold));
      await capturedTargets!.run(
        element,
        w,
        message,
        pickedChoice!,
        time: () => '07:05',
        quote: (_) {},
      );
      await _settle(t);

      final store = AgentContextViewStore.of(w);
      expect(store.open, isNotNull);
      expect(store.open!.agentId, 'agent-kirby');
      expect(store.open!.messageId, 'msg-1');
      expect(store.answer, isA<AgentContextViewAnswerOk>());
    });
  });

  group('AgentContextViewHost desktop side column & phone overlay', () {
    testWidgets(
      'desktop side column renders header, VerifiedMark, body, Copy raw, and Close',
      (t) async {
        final (w, transport) = await _setupWorkspace(
          t,
          size: const Size(1400, 900),
        );
        final payload = _okContextJson();
        transport.routes['GET /agents/agent-kirby/context-view/status'] = (_) =>
            _availableStatusJson();
        transport.routes['GET /agents/agent-kirby/messages/msg-1/context'] = (
          _,
        ) => payload;

        String? copiedText;
        t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (call) async {
            if (call.method == 'Clipboard.setData') {
              copiedText = (call.arguments as Map)['text'] as String?;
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

        await t.pumpWidget(
          MaterialApp(
            theme: raftTheme(),
            home: RaftToastHost(
              child: Scaffold(
                body: ChannelSideArea(
                  controller: w,
                  child: const SizedBox.expand(key: Key('chat-pane')),
                ),
              ),
            ),
          ),
        );
        await t.pump();

        final store = AgentContextViewStore.of(w);
        unawaited(store.openFor(_sampleView()));
        await _settle(t);

        expect(
          find.byKey(const ValueKey('agent-context-view-section')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('agent-context-view-header')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('agent-context-view-verified')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('agent-context-view-content')),
          findsOneWidget,
        );

        final copyButton = find.byKey(
          const ValueKey('agent-context-view-copy-raw'),
        );
        expect(copyButton, findsOneWidget);
        await t.tap(copyButton);
        await _settle(t);

        expect(copiedText, isNotNull);
        expect(jsonDecode(copiedText!), payload['context']);
        expect(find.text('Raw request copied'), findsOneWidget);

        await t.tap(find.byKey(const ValueKey('agent-context-view-close')));
        await t.pump();
        expect(store.open, isNull);
        expect(
          find.byKey(const ValueKey('agent-context-view-section')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'desktop Escape leaves side column open; X closes and restores focus to opener',
      (t) async {
        final (w, transport) = await _setupWorkspace(
          t,
          size: const Size(1400, 900),
        );
        transport.routes['GET /agents/agent-kirby/context-view/status'] = (_) =>
            _availableStatusJson();
        transport.routes['GET /agents/agent-kirby/messages/msg-1/context'] = (
          _,
        ) => _okContextJson();

        final openerFocus = FocusNode(debugLabel: 'opener');
        addTearDown(openerFocus.dispose);

        await t.pumpWidget(
          MaterialApp(
            theme: raftTheme(),
            home: Scaffold(
              body: ChannelSideArea(
                controller: w,
                child: Focus(
                  focusNode: openerFocus,
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
        );
        openerFocus.requestFocus();
        await t.pump();
        expect(openerFocus.hasFocus, isTrue);

        final store = AgentContextViewStore.of(w);
        unawaited(store.openFor(_sampleView()));
        await _settle(t);
        expect(
          find.byKey(const ValueKey('agent-context-view-section')),
          findsOneWidget,
        );

        await t.sendKeyEvent(LogicalKeyboardKey.escape);
        await t.pump();
        await t.pump();

        expect(store.open, isNotNull);
        expect(
          find.byKey(const ValueKey('agent-context-view-section')),
          findsOneWidget,
        );

        await t.tap(find.byKey(const ValueKey('agent-context-view-close')));
        await t.pump();
        await t.pump();

        expect(store.open, isNull);
        expect(
          find.byKey(const ValueKey('agent-context-view-section')),
          findsNothing,
        );
        expect(openerFocus.hasFocus, isTrue);
      },
    );

    testWidgets(
      'phone Escape closes compact overlay and restores focus to opener',
      (t) async {
        final (w, transport) = await _setupWorkspace(
          t,
          size: const Size(390, 844),
        );
        transport.routes['GET /agents/agent-kirby/context-view/status'] = (_) =>
            _availableStatusJson();
        transport.routes['GET /agents/agent-kirby/messages/msg-1/context'] = (
          _,
        ) => _okContextJson();

        final openerFocus = FocusNode(debugLabel: 'opener');
        addTearDown(openerFocus.dispose);

        await t.pumpWidget(
          MaterialApp(
            theme: raftTheme(),
            home: Scaffold(
              body: Stack(
                fit: StackFit.expand,
                children: [
                  Focus(focusNode: openerFocus, child: const SizedBox.expand()),
                  AgentContextViewPhoneOverlay(controller: w),
                ],
              ),
            ),
          ),
        );
        openerFocus.requestFocus();
        await t.pump();
        expect(openerFocus.hasFocus, isTrue);

        final store = AgentContextViewStore.of(w);
        unawaited(store.openFor(_sampleView()));
        await _settle(t);
        expect(
          find.byKey(const ValueKey('agent-context-view-page')),
          findsOneWidget,
        );

        await t.sendKeyEvent(LogicalKeyboardKey.escape);
        await t.pump();
        await t.pump();

        expect(store.open, isNull);
        expect(
          find.byKey(const ValueKey('agent-context-view-page')),
          findsNothing,
        );
        expect(openerFocus.hasFocus, isTrue);
      },
    );

    testWidgets('switching channel closes open context view panel', (t) async {
      final (w, transport) = await _setupWorkspace(
        t,
        size: const Size(1400, 900),
      );
      transport.routes['GET /agents/agent-kirby/context-view/status'] = (_) =>
          _availableStatusJson();
      transport.routes['GET /agents/agent-kirby/messages/msg-1/context'] = (
        _,
      ) => _okContextJson();

      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Scaffold(
            body: ChannelSideArea(
              controller: w,
              child: const SizedBox.expand(),
            ),
          ),
        ),
      );
      await t.pump();

      final store = AgentContextViewStore.of(w);
      unawaited(store.openFor(_sampleView(hostChannelId: 'c1')));
      await _settle(t);
      expect(
        find.byKey(const ValueKey('agent-context-view-section')),
        findsOneWidget,
      );

      w.channel = RaftChannel({'id': 'c2', 'name': 'other', 'joined': true});
      w.channels = [...w.channels, w.channel!];
      w.notifyListeners();
      await t.pump();

      expect(store.open, isNull);
      expect(
        find.byKey(const ValueKey('agent-context-view-section')),
        findsNothing,
      );
    });

    testWidgets(
      'phone overlay renders PhoneHeader with Back and no Close X, Back closes',
      (t) async {
        final (w, transport) = await _setupWorkspace(
          t,
          size: const Size(390, 844),
        );
        transport.routes['GET /agents/agent-kirby/context-view/status'] = (_) =>
            _availableStatusJson();
        transport.routes['GET /agents/agent-kirby/messages/msg-1/context'] = (
          _,
        ) => _okContextJson();

        await t.pumpWidget(
          MaterialApp(
            theme: raftTheme(),
            home: Scaffold(
              body: Stack(
                fit: StackFit.expand,
                children: [
                  RaftAdaptiveWorkspace(
                    sidebar: const SizedBox.shrink(),
                    rail: const SizedBox.shrink(),
                    content: ChannelSideArea(
                      controller: w,
                      child: const SizedBox.expand(),
                    ),
                  ),
                  AgentContextViewPhoneOverlay(controller: w),
                ],
              ),
            ),
          ),
        );
        await t.pump();

        final store = AgentContextViewStore.of(w);
        unawaited(store.openFor(_sampleView()));
        await _settle(t);

        expect(
          find.byKey(const ValueKey('agent-context-view-page')),
          findsOneWidget,
        );
        expect(find.byType(RaftAgentContextViewPhoneHeader), findsOneWidget);
        expect(
          find.byKey(const ValueKey('agent-context-view-back')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('agent-context-view-close')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('agent-context-view-verified')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('agent-context-view-copy-raw')),
          findsOneWidget,
        );

        await t.tap(find.byKey(const ValueKey('agent-context-view-back')));
        await t.pump();

        expect(store.open, isNull);
        expect(
          find.byKey(const ValueKey('agent-context-view-page')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'Open computer closes context, profile, and thread and navigates when allowed',
      (t) async {
        final (w, transport) = await _setupWorkspace(
          t,
          role: 'owner',
          size: const Size(1400, 900),
        );
        transport.routes['GET /servers/s1/machines'] = (_) => {
          'machines': [
            {'id': 'comp-1', 'name': 'K8-Plus', 'status': 'online'},
          ],
        };
        transport.routes['GET /agents/agent-kirby/context-view/status'] = (_) =>
            _availableStatusJson();
        transport.routes['GET /agents/agent-kirby/messages/msg-1/context'] = (
          _,
        ) => _newerFormatFailureJson();

        await t.runAsync(
          () => w.services.entityDirectory.refresh(
            WorkspaceEntityKind.computers,
            force: true,
          ),
        );

        w.openProfile(RaftProfileKind.agent, 'agent-kirby');
        w.messageDomain.state.threadChannelId = 't-1';

        await t.pumpWidget(
          MaterialApp(
            theme: raftTheme(),
            home: Scaffold(body: AgentContextViewHost(controller: w)),
          ),
        );

        final store = AgentContextViewStore.of(w);
        unawaited(store.openFor(_sampleView()));
        await _settle(t);

        final openComputerBtn = find.byKey(
          const ValueKey('agent-context-view-open-computer'),
        );
        expect(openComputerBtn, findsOneWidget);

        await t.tap(openComputerBtn);
        await t.pump();

        expect(store.open, isNull);
        expect(w.location.route, RaftRoute.computer);
        expect(w.location.entityId, 'comp-1');
        expect(w.location.profile, isNull);
        expect(w.threadChannelId, isNull);
      },
    );

    testWidgets('Open computer is omitted when computer is not in directory', (
      t,
    ) async {
      final (w, transport) = await _setupWorkspace(
        t,
        role: 'owner',
        size: const Size(1400, 900),
      );
      transport.routes['GET /servers/s1/machines'] = (_) => {
        'machines': [
          {'id': 'comp-other', 'name': 'Other', 'status': 'online'},
        ],
      };
      transport.routes['GET /agents/agent-kirby/context-view/status'] = (_) =>
          _availableStatusJson(computerId: 'comp-missing');
      transport.routes['GET /agents/agent-kirby/messages/msg-1/context'] = (
        _,
      ) => _newerFormatFailureJson(computerId: 'comp-missing');

      await t.runAsync(
        () => w.services.entityDirectory.refresh(
          WorkspaceEntityKind.computers,
          force: true,
        ),
      );

      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Scaffold(body: AgentContextViewHost(controller: w)),
        ),
      );

      final store = AgentContextViewStore.of(w);
      unawaited(store.openFor(_sampleView()));
      await _settle(t);

      expect(
        find.byKey(const ValueKey('agent-context-view-newerSessionFormat')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('agent-context-view-open-computer')),
        findsNothing,
      );
    });

    testWidgets('Open computer is omitted when viewer lacks viewMachines', (
      t,
    ) async {
      final (w, transport) = await _setupWorkspace(
        t,
        role: 'guest',
        size: const Size(1400, 900),
      );
      transport.routes['GET /agents/agent-kirby/context-view/status'] = (_) =>
          _availableStatusJson();
      transport.routes['GET /agents/agent-kirby/messages/msg-1/context'] = (
        _,
      ) => _newerFormatFailureJson();

      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Scaffold(body: AgentContextViewHost(controller: w)),
        ),
      );

      final store = AgentContextViewStore.of(w);
      unawaited(store.openFor(_sampleView()));
      await _settle(t);

      expect(
        find.byKey(const ValueKey('agent-context-view-newerSessionFormat')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('agent-context-view-open-computer')),
        findsNothing,
      );
    });
  });

  group(
    'Real WorkspaceView phone overlay, desktop Escape, Guest, and role changes',
    () {
      void wireContextRoutes(MessageAdapter api) {
        api.routes['GET /agents/a1/context-view/status'] = (_) =>
            _availableStatusJson();
        api.routes['GET /agents/a1/messages/msg-1/context'] = (_) =>
            _okContextJson();
        api.routes['GET /agents/a1/context-views'] = (_) => {'views': []};
      }

      OpenAgentContextView workspaceViewSample({
        String conversationId = 'c1',
      }) => OpenAgentContextView(
        agentId: 'a1',
        messageId: 'msg-1',
        agentName: 'Cindy',
        agentAvatarUrl: null,
        content: 'Started the rollout; screenshots next.',
        createdAt: '2026-12-09T07:00:00Z',
        conversationId: conversationId,
        hostChannelId: 'c1',
        channelLabel: 'general',
      );

      testWidgets(
        'C-B1: opening Context View from a phone thread renders visibly above thread; Back and system Back keep thread open',
        (t) async {
          const size = Size(390, 844);
          final (w, api) = await mountWorkspace(
            t,
            size,
            platform: closePlatform(size),
          );
          wireContextRoutes(api);

          await t.runAsync(
            () => w.openThreadIdentity(
              parentChannelId: 'c1',
              parentMessageId: 'mt',
              initialThreadChannelId: 't1',
            ),
          );
          await frames(t, 25);
          expect(w.location.thread, isNotNull);

          final store = AgentContextViewStore.of(w);
          unawaited(store.openFor(workspaceViewSample(conversationId: 't1')));
          await frames(t, 25);

          expect(
            find.byKey(
              const ValueKey('agent-context-view-page'),
              skipOffstage: true,
            ),
            findsOneWidget,
          );
          expect(
            find.byKey(
              const ValueKey('agent-context-view-page'),
              skipOffstage: false,
            ),
            findsOneWidget,
          );

          await t.tap(find.byKey(const ValueKey('agent-context-view-back')));
          await frames(t, 20);
          expect(store.open, isNull);
          expect(
            find.byKey(const ValueKey('agent-context-view-page')),
            findsNothing,
          );
          expect(w.location.thread, isNotNull);

          // Re-open and dismiss with system Back (handlePopRoute): thread stays open.
          unawaited(store.openFor(workspaceViewSample(conversationId: 't1')));
          await frames(t, 25);
          expect(
            find.byKey(const ValueKey('agent-context-view-page')),
            findsOneWidget,
          );
          await systemBack(t);
          expect(store.open, isNull);
          expect(w.location.thread, isNotNull);
        },
      );

      testWidgets(
        'C-B2 (without Tasks): phone overlay covers mobile detail header; Back, system Back, and Escape stay in channel',
        (t) async {
          const size = Size(390, 844);
          final (w, api) = await mountWorkspace(
            t,
            size,
            platform: closePlatform(size),
          );
          wireContextRoutes(api);
          expect(w.location.route, RaftRoute.channel);

          final store = AgentContextViewStore.of(w);
          unawaited(store.openFor(workspaceViewSample()));
          await frames(t, 25);

          final overlay = find.byKey(
            const ValueKey('agent-context-view-phone-overlay'),
          );
          expect(overlay, findsOneWidget);
          expect(t.getRect(overlay), const Rect.fromLTWH(0, 0, 390, 844));
          expect(
            find.byKey(const ValueKey('agent-context-view-page')),
            findsOneWidget,
          );
          expect(
            find
                .byKey(const Key('workspace-mobile-detail-header'))
                .hitTestable(),
            findsNothing,
          );

          // Back button closes Context View and stays in channel.
          await t.tap(find.byKey(const ValueKey('agent-context-view-back')));
          await frames(t, 20);
          expect(store.open, isNull);
          expect(w.location.route, RaftRoute.channel);
          expect(w.location.entityId, 'c1');

          // System Back closes Context View and stays in channel.
          unawaited(store.openFor(workspaceViewSample()));
          await frames(t, 25);
          await systemBack(t);
          expect(store.open, isNull);
          expect(w.location.route, RaftRoute.channel);
          expect(w.location.entityId, 'c1');

          // Escape closes Context View and stays in channel.
          unawaited(store.openFor(workspaceViewSample()));
          await frames(t, 25);
          await pressEscape(t);
          expect(store.open, isNull);
          expect(w.location.route, RaftRoute.channel);
          expect(w.location.entityId, 'c1');
        },
      );

      testWidgets(
        'C-B2 (with Tasks open): no channel-side-switch above Context View; Back preserves Tasks state',
        (t) async {
          const size = Size(390, 844);
          final (w, api) = await mountWorkspace(
            t,
            size,
            platform: closePlatform(size),
          );
          wireContextRoutes(api);

          ChannelSideCards.toggle(w, ChannelSideCard.tasks);
          await frames(t, 20);
          expect(ChannelSideCards.open(w), contains(ChannelSideCard.tasks));

          final store = AgentContextViewStore.of(w);
          unawaited(store.openFor(workspaceViewSample()));
          await frames(t, 25);

          expect(find.byKey(const Key('channel-side-switch')), findsNothing);
          expect(
            find.byKey(const ValueKey('agent-context-view-page')),
            findsOneWidget,
          );

          await t.tap(find.byKey(const ValueKey('agent-context-view-back')));
          await frames(t, 20);
          expect(store.open, isNull);
          expect(ChannelSideCards.open(w), contains(ChannelSideCard.tasks));
        },
      );

      testWidgets(
        'C-B2 (Guest): guestHomeCovered returns true and notifies when Context View opens',
        (t) async {
          final (w, transport) = await _setupWorkspace(
            t,
            role: 'guest',
            size: const Size(390, 844),
          );
          transport.routes['GET /agents/agent-kirby/context-view/status'] = (
            _,
          ) => _availableStatusJson();
          transport.routes['GET /agents/agent-kirby/messages/msg-1/context'] = (
            _,
          ) => _okContextJson();
          w.navigation.guestHome = RaftLocation.at(
            serverSlug: 's1',
            route: RaftRoute.channel,
            entityId: 'c1',
          );
          var notifications = 0;
          final changes = guestHomeCoverChanges(w);
          void onCoverChange() => notifications++;
          changes.addListener(onCoverChange);
          addTearDown(() => changes.removeListener(onCoverChange));

          expect(guestHomeCovered(w), isFalse);
          final store = AgentContextViewStore.of(w);
          unawaited(store.openFor(_sampleView()));
          await _settle(t);

          expect(guestHomeCovered(w), isTrue);
          expect(notifications, greaterThan(0));

          store.close();
          expect(guestHomeCovered(w), isFalse);
        },
      );

      testWidgets(
        'Important 3: applyMembershipRole (admin -> guest) invalidates status cache and closes open view',
        (t) async {
          const size = Size(1280, 800);
          final (w, api) = await mountWorkspace(
            t,
            size,
            platform: closePlatform(size),
          );
          wireContextRoutes(api);

          final store = AgentContextViewStore.of(w);
          unawaited(store.openFor(workspaceViewSample()));
          await frames(t, 25);

          expect(store.open, isNotNull);
          expect(
            store.statusEntryFor('a1'),
            isA<AgentContextViewStatusEntryLoaded>(),
          );

          w.applyMembershipRole({
            'userId': w.client.user!.id,
            'serverId': w.server!.id,
            'role': 'guest',
          });
          await frames(t, 10);

          expect(store.open, isNull);
          expect(store.statusEntryFor('a1'), isNull);
          expect(
            find.byKey(const ValueKey('agent-context-view-section')),
            findsNothing,
          );
        },
      );

      testWidgets(
        'Important 2: desktop WorkspaceView Escape leaves Context View open while X closes it',
        (t) async {
          const size = Size(1280, 800);
          final (w, api) = await mountWorkspace(
            t,
            size,
            platform: closePlatform(size),
          );
          wireContextRoutes(api);

          final store = AgentContextViewStore.of(w);
          unawaited(store.openFor(workspaceViewSample()));
          await frames(t, 25);

          expect(
            find.byKey(const ValueKey('agent-context-view-section')),
            findsOneWidget,
          );

          await pressEscape(t);
          expect(store.open, isNotNull);
          expect(
            find.byKey(const ValueKey('agent-context-view-section')),
            findsOneWidget,
          );

          await t.tap(find.byKey(const ValueKey('agent-context-view-close')));
          await frames(t, 20);
          expect(store.open, isNull);
          expect(
            find.byKey(const ValueKey('agent-context-view-section')),
            findsNothing,
          );
        },
      );

      testWidgets(
        'Minor 3: MessageMenuTargets resolves host DM for a thread attached to a DM',
        (t) async {
          final (w, _) = await _setupWorkspace(t);
          final dm = RaftChannel({'id': 'dm-1', 'type': 'dm', 'name': ''});
          final threadChannel = RaftChannel({
            'id': 't-dm-1',
            'type': 'thread',
            'parentChannelId': 'dm-1',
            'name': '',
          });
          w.dms = [dm];
          w.channel = threadChannel;
          w.messageDomain.state.threadChannelId = 't-dm-1';

          OpenAgentContextView? target;
          await t.pumpWidget(
            MaterialApp(
              theme: raftTheme(),
              home: Builder(
                builder: (context) {
                  target = MessageMenuTargets.of(
                    context,
                    w,
                    _agentMessage(channelId: 't-dm-1'),
                    threadPanel: true,
                    parentTile: false,
                    summary: null,
                    active: true,
                  ).viewContext;
                  return const SizedBox.shrink();
                },
              ),
            ),
          );

          expect(target, isNotNull);
          expect(target!.hostChannelId, 'dm-1');
          expect(target!.conversationId, 't-dm-1');
          expect(target!.channelLabel, isNull);
        },
      );
    },
  );
}
