import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/feature_flag_client_facts.dart';
import 'package:raft_flutter/data/source_time_formatter.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/chat_view.dart';
import 'package:raft_flutter/features/conversation_panel.dart';
import 'package:raft_flutter/features/message_edit_session.dart';
import 'package:raft_flutter/features/workspace_view.dart';
import 'package:raft_ui/raft_ui.dart';

import 'flutter_test_config.dart' show leakDebt;
import 'message_presentation_test.dart' show MessageAdapter;
import 'support/app_services_fixture.dart';
import 'support/close_support.dart' show frames, systemBack;
import 'workspace_source_location_contract_test.dart' show pageFixture;

class _Client extends RaftClient {
  _Client(MessageAdapter api)
    : super(
        origin: 'https://example.invalid',
        sessionStore: MemorySessionStore(),
        transport: Dio()..httpClientAdapter = api,
      );

  final live = StreamController<RaftEvent>.broadcast(sync: true);

  @override
  Stream<RaftEvent> get events => live.stream;
}

void main() {
  // The conversation panel's Files tab builds the workspace's files store,
  // which lives as long as the workspace (as in panel_revisit_cache_test).
  leakDebt(const ['SourceChannelFilesStore']);

  const phone = Size(390, 844);
  late DateTime now;
  late MessageAdapter api;
  late WorkspaceController w;

  Map<String, dynamic> row(
    String id,
    int seq, {
    String senderId = 'alice',
    String senderName = 'Alice',
    String? content,
    String channelId = 'c1',
  }) {
    final until = now.add(const Duration(seconds: 90));
    return {
      'id': id,
      'channelId': channelId,
      'seq': seq,
      'senderId': senderId,
      'senderType': 'user',
      'senderName': senderName,
      'messageType': 'chat',
      'createdAt': until
          .subtract(const Duration(minutes: 2))
          .toUtc()
          .toIso8601String(),
      'mutableUntil': until.toUtc().toIso8601String(),
      'content': content ?? 'Body $id',
    };
  }

  Map<String, dynamic> copy(String content, int revision) => {
    'content': content,
    'bodyRevision': '$revision',
    'mutableUntil': now
        .add(const Duration(seconds: 90))
        .toUtc()
        .toIso8601String(),
  };

  void routes() {
    api.routes['POST /feature-flags/evaluate'] = (_) => {
      'evaluations': [
        {'key': RaftFeatureFlags.messageEditDelete, 'enabled': true},
      ],
    };
    api.routes['GET /messages/m1/edit'] = (_) => copy('Body m1', 1);
  }

  Finder menuEdit() => find.byKey(const ValueKey('message-menu-edit'));
  Finder phoneBox(String id) =>
      find.byKey(ValueKey('message-edit-composer-$id'));
  Finder box(String id) =>
      find.descendant(of: phoneBox(id), matching: find.byType(EditableText));
  Finder cancel() => find.byKey(const ValueKey('message-edit-cancel'));
  Finder tile(String id) => find.byKey(ValueKey('message-$id'));

  Future<void> openShell(WidgetTester t) async {
    t.view.physicalSize = phone;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    now = t.binding.clock.now();
    final previousClock = sourceTimeNow;
    sourceTimeNow = t.binding.clock.now;
    addTearDown(() => sourceTimeNow = previousClock);
    final (workspace, adapter) = await pageFixture(t, section: 'chat');
    w = workspace;
    api = adapter;
    routes();
    final rows = [
      row('m1', 1),
      row('m2', 2, senderId: 'bob', senderName: 'Bob'),
    ];
    api.routes['GET /messages/channel/c1'] = (_) => {'messages': rows};
    api.routes['GET /channels/c1/available-mentions'] = (_) => {
      'humans': [],
      'agents': [],
    };
    api.routes['GET /agents'] = (_) => [];
    api.routes['GET /servers/s1/members'] = (_) => [];
    api.routes['GET /channels/threads/followers'] = (_) => {'threads': []};
    api.routes['GET /tasks'] = (_) => [];
    api.routes['GET /tasks/server'] = (_) => {'tasks': []};
    api.routes['GET /channels/c1/files'] = (_) => {'files': []};
    api.routes['GET /channels/c1/threads/m2/messages'] = (_) => {
      'messages': [],
    };
    w.messageDomain.ledger.ingest(
      rows,
      expectedGeneration: w.messageDomain.ledger.generation,
    );
    w.messageDomain.visibleIds['c1'] = {for (final r in rows) r['id']};
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme().copyWith(platform: TargetPlatform.android),
        home: withAppServices(
          WorkspaceView(
            controller: w,
            appearance: RaftAppearance(),
            onAppearance: (_) async {},
            onLogout: () async {},
          ),
        ),
      ),
    );
    await frames(t, 30);
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await frames(t, 10);
    addTearDown(() => t.pumpWidget(const SizedBox.shrink()));
  }

  Future<void> pickEditInShell(WidgetTester t) async {
    final body = find.text('Body m1');
    final rect = t.getRect(
      find.ancestor(of: body, matching: find.byType(RaftMessageRow)).first,
    );
    await t.longPressAt(Offset(rect.right - 4, rect.center.dy));
    await frames(t, 20);
    await t.tap(menuEdit());
    await frames(t, 20);
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await frames(t, 10);
  }

  testWidgets(
    'Martin R1 #971 (1): system back in phone thread opened while editing '
    'a channel message must close the thread without cancelling the channel '
    'edit',
    (t) async {
      await openShell(t);
      await pickEditInShell(t);
      expect(phoneBox('m1'), findsOne);
      await t.enterText(box('m1'), 'Body m1 unsaved work');
      await frames(t, 4);

      // Tap Bob's message to open its thread while the channel edit is open.
      await t.tap(find.text('Body m2'));
      await frames(t, 30);
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await frames(t, 15);
      expect(
        w.messageDomain.state.threadParent?.id,
        'm2',
        reason: 'precondition: thread for m2 is open on phone',
      );
      expect(
        MessageEditSession.of(w).open?.text,
        'Body m1 unsaved work',
        reason: 'precondition: channel edit is still open before Back',
      );

      // System Back on the thread page should close the thread, NOT silently
      // cancel the hidden channel edit while leaving the thread open.
      await systemBack(t);
      await frames(t, 20);

      final threadAfterBack = w.messageDomain.state.threadParent?.id;
      final editAfterBack = MessageEditSession.of(w).open?.text;
      expect(
        (thread: threadAfterBack, edit: editAfterBack),
        (thread: null, edit: 'Body m1 unsaved work'),
        reason:
            'Back on phone thread must close the thread and preserve the '
            'channel edit (hidden channel ConversationComposer inside '
            'Visibility(visible: false) mounted RaftBackDismiss on the thread '
            'route)',
      );
    },
  );

  testWidgets(
    'Martin R1 #971 (2): system back on phone ConversationPanel Files tab '
    'while editing in Chat tab must not silently cancel the off-screen edit',
    (t) async {
      t.view.physicalSize = phone;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(const SizedBox());
      now = t.binding.clock.now();
      final previousClock = sourceTimeNow;
      sourceTimeNow = t.binding.clock.now;
      addTearDown(() => sourceTimeNow = previousClock);
      api = MessageAdapter();
      api.routes['POST /auth/login'] = (_) => {
        'accessToken': 'fixture-only',
        'refreshToken': 'fixture-only',
        'user': {'id': 'alice'},
      };
      late _Client client;
      await t.runAsync(() async {
        client = _Client(api);
        await client.login('fixture', 'fixture');
        client.selectServer('s1');
        w = WorkspaceController(client);
      });
      addTearDown(client.live.close);
      addTearDown(w.dispose);
      w.server = RaftRecord({'id': 's1', 'role': 'member'});
      w.channel = RaftChannel({
        'id': 'c1',
        'name': 'test',
        'type': 'channel',
        'joined': true,
      });
      w.channels = [w.channel!];
      routes();
      api.routes['GET /agents'] = (_) => [];
      api.routes['GET /servers/s1/members'] = (_) => [
        {'id': 'alice', 'userId': 'alice', 'name': 'alice'},
      ];
      api.routes['GET /channels/c1/members'] = (_) => {
        'humans': [
          {'id': 'alice', 'userId': 'alice', 'name': 'alice'},
        ],
        'agents': [],
      };
      api.routes['GET /tasks'] = (_) => [];
      api.routes['GET /channels/c1/files'] = (_) => {'files': []};
      final m1 = row('m1', 1);
      final ledger = w.messageDomain.ledger..switchServer('s1');
      ledger.ingest([m1], expectedGeneration: ledger.generation);
      w.messageDomain.visibleIds['c1'] = {'m1'};
      final toasts = RaftToastController();
      addTearDown(toasts.dispose);
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme().copyWith(platform: TargetPlatform.android),
          supportedLocales: const [Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: RaftToastHost(
            controller: toasts,
            child: Scaffold(body: ConversationPanel(controller: w)),
          ),
        ),
      );
      addTearDown(() => t.pumpWidget(const SizedBox()));
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await t.pumpAndSettle();

      final rect = t.getRect(find.byType(RaftMessageRow).first);
      await t.longPressAt(Offset(rect.right - 4, rect.center.dy));
      await t.pumpAndSettle();
      await t.tap(menuEdit());
      await t.pumpAndSettle();
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await t.pumpAndSettle();
      expect(phoneBox('m1'), findsOne);
      await t.enterText(box('m1'), 'Unsaved edit in chat tab');
      await t.pump();

      // Switch to the Files tab; Chat stays mounted in PageView with
      // TickerMode(enabled: false).
      await t.tap(find.text('Files'));
      await t.pumpAndSettle();
      expect(
        MessageEditSession.of(w).open?.text,
        'Unsaved edit in chat tab',
        reason: 'precondition: edit stays open when switching channel tabs',
      );

      // System Back on the Files tab must NOT be swallowed by the off-screen
      // Chat tab's RaftBackDismiss to silently destroy the unsaved edit.
      await systemBack(t);
      await t.pumpAndSettle();

      expect(
        MessageEditSession.of(w).open?.text,
        'Unsaved edit in chat tab',
        reason: 'Back on Files tab must not silently cancel an off-screen Chat edit',
      );
    },
  );

  testWidgets(
    'Martin R1 #971 (3): long message edited on phone must expand '
    '(collapseLongMessages == false) matching Web MessageItem !!editSession',
    (t) async {
      t.view.physicalSize = phone;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(const SizedBox());
      now = t.binding.clock.now();
      final previousClock = sourceTimeNow;
      sourceTimeNow = t.binding.clock.now;
      addTearDown(() => sourceTimeNow = previousClock);
      api = MessageAdapter();
      api.routes['POST /auth/login'] = (_) => {
        'accessToken': 'fixture-only',
        'refreshToken': 'fixture-only',
        'user': {'id': 'alice'},
      };
      late _Client client;
      await t.runAsync(() async {
        client = _Client(api);
        await client.login('fixture', 'fixture');
        client.selectServer('s1');
        w = WorkspaceController(client);
      });
      addTearDown(client.live.close);
      addTearDown(w.dispose);
      w.server = RaftRecord({'id': 's1', 'role': 'member'});
      w.channel = RaftChannel({
        'id': 'c1',
        'name': 'test',
        'joined': true,
        'collapseLongMessages': true,
      });
      w.channels = [w.channel!];
      final longBody = List.generate(
        28,
        (i) => 'Line ${i + 1} of Alice long message content for collapse test.',
      ).join('\n');
      api.routes['POST /feature-flags/evaluate'] = (_) => {
        'evaluations': [
          {'key': RaftFeatureFlags.messageEditDelete, 'enabled': true},
        ],
      };
      api.routes['GET /messages/m1/edit'] = (_) => copy(longBody, 1);
      api.routes['GET /agents'] = (_) => [];
      api.routes['GET /servers/s1/members'] = (_) => [
        {'id': 'alice', 'userId': 'alice', 'name': 'alice'},
      ];
      api.routes['GET /channels/c1/members'] = (_) => {
        'humans': [
          {'id': 'alice', 'userId': 'alice', 'name': 'alice'},
        ],
        'agents': [],
      };
      api.routes['GET /tasks'] = (_) => [];
      final m1 = row('m1', 1, content: longBody);
      final ledger = w.messageDomain.ledger..switchServer('s1');
      ledger.ingest([m1], expectedGeneration: ledger.generation);
      w.messageDomain.visibleIds['c1'] = {'m1'};
      final toasts = RaftToastController();
      addTearDown(toasts.dispose);
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme().copyWith(platform: TargetPlatform.android),
          supportedLocales: const [Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: RaftToastHost(
            controller: toasts,
            child: Scaffold(body: RaftChatView(controller: w)),
          ),
        ),
      );
      addTearDown(() => t.pumpWidget(const SizedBox()));
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await t.pumpAndSettle();

      expect(
        t.widget<RaftMessageTile>(tile('m1')).collapseLongMessages,
        isTrue,
        reason: 'precondition: long message starts collapsible',
      );
      expect(
        find.text('Show More'),
        findsOne,
        reason:
            'precondition: long message is visibly collapsed behind Show More',
      );

      final rect = t.getRect(find.byType(RaftMessageRow).first);
      await t.longPressAt(Offset(rect.right - 4, rect.top + 20));
      await t.pumpAndSettle();
      await t.tap(menuEdit());
      await t.pumpAndSettle();
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await t.pumpAndSettle();

      expect(phoneBox('m1'), findsOne);
      expect(t.widget<RaftMessageTile>(tile('m1')).highlighted, isTrue);
      expect(
        t.widget<RaftMessageTile>(tile('m1')).collapseLongMessages,
        isFalse,
        reason:
            'Web MessageItem.tsx:4758 disables collapse while !!editSession '
            '(both inline and composer surfaces)',
      );
      expect(
        find.text('Show More'),
        findsNothing,
        reason: 'edited message row must expand so its full text is visible',
      );
    },
  );

  testWidgets('Martin R1 #971 (4): tapping 22dp right of Cancel X '
      'center (inside 48dp Android touch target, in _ComposerHost right '
      'padding) must cancel the edit', (t) async {
    t.view.physicalSize = phone;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const SizedBox());
    now = t.binding.clock.now();
    final previousClock = sourceTimeNow;
    sourceTimeNow = t.binding.clock.now;
    addTearDown(() => sourceTimeNow = previousClock);
    api = MessageAdapter();
    api.routes['POST /auth/login'] = (_) => {
      'accessToken': 'fixture-only',
      'refreshToken': 'fixture-only',
      'user': {'id': 'alice'},
    };
    late _Client client;
    await t.runAsync(() async {
      client = _Client(api);
      await client.login('fixture', 'fixture');
      client.selectServer('s1');
      w = WorkspaceController(client);
    });
    addTearDown(client.live.close);
    addTearDown(w.dispose);
    w.server = RaftRecord({'id': 's1', 'role': 'member'});
    w.channel = RaftChannel({'id': 'c1', 'name': 'test', 'joined': true});
    w.channels = [w.channel!];
    routes();
    api.routes['GET /agents'] = (_) => [];
    api.routes['GET /servers/s1/members'] = (_) => [];
    api.routes['GET /channels/c1/members'] = (_) => {
      'humans': [],
      'agents': [],
    };
    api.routes['GET /tasks'] = (_) => [];
    final m1 = row('m1', 1);
    final ledger = w.messageDomain.ledger..switchServer('s1');
    ledger.ingest([m1], expectedGeneration: ledger.generation);
    w.messageDomain.visibleIds['c1'] = {'m1'};
    final toasts = RaftToastController();
    addTearDown(toasts.dispose);
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme().copyWith(platform: TargetPlatform.android),
        home: RaftToastHost(
          controller: toasts,
          child: Scaffold(body: RaftChatView(controller: w)),
        ),
      ),
    );
    addTearDown(() => t.pumpWidget(const SizedBox()));
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await t.pumpAndSettle();

    final rect = t.getRect(find.byType(RaftMessageRow).first);
    await t.longPressAt(Offset(rect.right - 4, rect.center.dy));
    await t.pumpAndSettle();
    await t.tap(menuEdit());
    await t.pumpAndSettle();
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await t.pumpAndSettle();
    expect(phoneBox('m1'), findsOne);

    // Visual Cancel X is 32x32 at right edge of compact RaftComposer;
    // _ComposerHost adds 12dp right padding OUTSIDE RaftTapSlopHost.
    // A tap 22dp right of center is within the 24dp radius of a 48x48dp touch
    // target and inside the screen (390px wide).
    final xRect = t.getRect(cancel());
    final edgeTap = Offset(xRect.center.dx + 22, xRect.center.dy);
    expect(edgeTap.dx, lessThan(phone.width));
    await t.tapAt(edgeTap);
    await t.pumpAndSettle();

    expect(
      phoneBox('m1'),
      findsNothing,
      reason:
          'Cancel X 48dp touch target must extend into _ComposerHost outer '
          'padding (tap at center+22dp was dropped because RaftTapSlopHost '
          'is inside _ComposerHost padding)',
    );
  });
}
