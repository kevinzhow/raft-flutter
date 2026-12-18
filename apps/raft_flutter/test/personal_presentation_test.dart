import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_flutter/data/search_memory.dart';
import 'package:raft_flutter/data/personal_presentation.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/agent_metadata_projection.dart';
import 'package:raft_flutter/features/appearance_section.dart';
import 'package:raft_flutter/features/chat_agent_presentation.dart';
import 'package:raft_flutter/features/composer_send_key_setting.dart';
import 'package:raft_flutter/features/message_agent_presentation.dart';
import 'package:raft_flutter/features/message_reference_directory.dart';
import 'package:raft_flutter/features/settings_anchor.dart';
import 'package:raft_flutter/features/working_agents.dart';
import 'package:raft_flutter/features/workspace_view.dart';

import 'mounted_message_navigation_test.dart' show pageFixture;
import 'support/app_services_fixture.dart';
import 'support/integ_fixture.dart';

class _Storage implements SearchMemoryStorage {
  final values = <String, String>{};
  final pending = <String, Completer<String?>>{};
  @override
  Future<String?> read(String key) async => pending[key]?.future ?? values[key];
  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }
}

class _SyncStorage extends _Storage implements SynchronousSearchMemoryStorage {
  @override
  bool get ready => true;
  @override
  String? readSync(String key) => values[key];
}

class _Workspace extends WorkspaceController {
  _Workspace(super.client);
  List<Map<String, dynamic>> agents = [
    {'id': 'a', 'name': 'Cindy', 'model': 'actual-model', 'runtime': 'codex'},
  ];
  List<Map<String, dynamic>> members = const [];
  Completer<dynamic>? pendingAgents;
  @override
  Future<dynamic> query(String path, {Map<String, dynamic>? query}) async =>
      path == '/agents'
      ? pendingAgents?.future ?? agents
      : path.endsWith('/members')
      ? members
      : [];
}

void main() {
  test(
    'preloaded storage: the stored choice is in place before bind yields',
    () {
      final storage = _SyncStorage();
      final key = PersonalPresentationStore(storage: storage)
          .scopeKey('https://fixture.invalid', 'u')!;
      storage.values[key] = jsonEncode({
        'font': 'lg',
        'liveActivity': false,
        'modelName': true,
        'hideEmptySections': true,
      });
      final store = PersonalPresentationStore(storage: storage, desktop: true);
      var notified = 0;
      store.addListener(() => notified++);
      // Not awaited: this is the state the first frame builds from.
      unawaited(store.bind('https://fixture.invalid', 'u'));
      expect(store.value.font, 'lg');
      expect(
        store.value.hideEmptySections,
        isTrue,
        reason: 'stored choice overrides the off default',
      );
      expect(store.value.liveActivity, isFalse);
      expect(
        notified,
        1,
        reason: 'one notification, no defaults frame in between',
      );
    },
  );

  test('local choice beats profile seed; corrupt storage and native/web defaults are safe', () async {
    final storage = _Storage();
    final store = PersonalPresentationStore(storage: storage, desktop: true);
    await store.bind('https://fixture.invalid', 'u', profileFont: 'lg');
    expect(store.value.font, 'lg');
    expect(store.value.hideEmptySections, isFalse);
    final captured = store.key;
    store.update(
      captured,
      font: 'sm',
      liveActivity: false,
      hideEmptySections: true,
    );
    await store.writes;
    final again = PersonalPresentationStore(storage: storage);
    await again.bind('https://fixture.invalid', 'u', profileFont: 'lg');
    expect(again.value.font, 'sm');
    expect(again.value.liveActivity, isFalse);
    expect(again.value.hideEmptySections, isTrue);
    await again.bind('https://other.invalid', 'u');
    expect(again.value.font, 'md');
    expect(again.value.hideEmptySections, isFalse);
    storage.values[again.key!] = '{corrupt';
    final corrupt = PersonalPresentationStore(storage: storage, desktop: true);
    await corrupt.bind('https://other.invalid', 'u');
    expect(corrupt.value.font, 'md');
    expect(corrupt.value.hideEmptySections, isFalse);
    final legacyKey = corrupt.scopeKey('https://fixture.invalid', 'legacy')!;
    storage.values[legacyKey] = jsonEncode({'font': 'lg'});
    await corrupt.bind('https://fixture.invalid', 'legacy');
    expect(corrupt.value.font, 'lg');
    expect(corrupt.value.hideEmptySections, isFalse);
    expect(jsonDecode(storage.values[captured!]!), isNot(contains('model')));
    store.dispose();
    again.dispose();
    corrupt.dispose();
  });
  test(
    'late reads cannot overwrite a chosen font or follow a different account',
    () async {
      final storage = _Storage();
      final active = PersonalPresentationStore(storage: storage);
      final key = active.scopeKey('https://fixture.invalid', 'old')!;
      storage.pending[key] = Completer<String?>();
      final pending = active.bind('https://fixture.invalid', 'old');
      active.update(key, font: 'lg');
      storage.pending[key]!.complete('{"font":"sm"}');
      await pending;
      expect(active.value.font, 'lg');
      final oldKey = active.key;
      await active.bind('https://fixture.invalid', 'next');
      expect(active.update(oldKey, font: 'sm', modelName: false), isFalse);
      expect(active.value.font, 'md');
      expect(active.value.modelName, isTrue);
      await active.writes;
      active.dispose();
    },
  );
  test('late old-account preferences cannot follow a principal change; late profile seed respects local choice', () async {
    final storage = _Storage();
    final store = PersonalPresentationStore(storage: storage);
    final oldKey = store.scopeKey('https://fixture.invalid', 'old')!;
    storage.pending[oldKey] = Completer<String?>();
    final oldRead = store.bind('https://fixture.invalid', 'old');
    await store.bind('https://fixture.invalid', 'next');
    storage.pending[oldKey]!.complete('{"font":"lg","modelName":false}');
    await oldRead;
    expect(store.value.font, 'md');
    expect(store.value.modelName, isTrue);
    await store.bind('https://fixture.invalid', 'next', profileFont: 'lg');
    expect(store.value.font, 'lg');
    store.update(store.key, font: 'sm');
    await store.bind('https://fixture.invalid', 'next', profileFont: 'lg');
    expect(store.value.font, 'sm');
    await store.writes;
    store.dispose();
  });
  test('real work signal lifecycle ignores absent/foreign agents, terminal clears and heartbeat does not manufacture work', () async {
    final client = RaftClient(
      origin: 'https://fixture.invalid',
      sessionStore: MemorySessionStore(),
    )..user = RaftRecord({'id': 'u'});
    client.selectServer('s');
    final w = _Workspace(client)
      ..server = RaftRecord({'id': 's', 'role': 'owner'});
    final directory = MessageReferenceDirectory(w);
    await Future<void>.delayed(Duration.zero);
    var now = DateTime.utc(2026, 10, 8);
    final activity = ChatAgentPresentation(w, directory, clock: () => now);
    expect(activity.modelLabel('a'), 'actual-model');
    void signal(Map<String, dynamic> data) =>
        activity.event(RaftEvent('agent:activity', data));
    signal({'agentId': 'absent', 'activity': 'working'});
    expect(activity.working.firstOrNull, isNull);
    signal({'agentId': 'a', 'activity': 'working', 'serverId': 'other'});
    expect(activity.working.firstOrNull, isNull);
    signal({'agentId': 'a', 'activity': 'working', 'isHeartbeat': true});
    expect(activity.working.firstOrNull, isNull);
    signal({
      'agentId': 'a',
      'activity': 'working',
      'detail': 'Actual task',
      'serverSeq': '1',
    });
    expect(activity.working.first.text, 'Actual task');
    signal({'agentId': 'a', 'activity': 'thinking', 'serverSeq': '0'});
    expect(activity.working.first.text, 'Actual task');
    now = now.add(const Duration(seconds: 60));
    signal({
      'agentId': 'a',
      'activity': 'working',
      'detail': 'Still working',
      'isHeartbeat': true,
      'serverSeq': '2',
    });
    expect(activity.items.length, 1);
    now = now.add(const Duration(seconds: 91));
    activity.prune();
    expect(activity.working.firstOrNull, isNull);
    signal({'agentId': 'a', 'activity': 'thinking', 'serverSeq': '3'});
    expect(activity.working.first.text, 'Thinking…');
    signal({'agentId': 'a', 'activity': 'online', 'serverSeq': '4'});
    // Idle: listed for the 5 second grace period, then gone.
    expect(activity.working.first.text, 'Thinking…');
    now = now.add(const Duration(seconds: 5));
    activity.prune();
    expect(activity.working.firstOrNull, isNull);
    signal({'agentId': 'a', 'activity': 'error'});
    expect(activity.working.firstOrNull, isNull);
    signal({'agentId': 'a', 'activity': 'working', 'serverSeq': '5'});
    w.server = RaftRecord({'id': 's', 'role': 'guest'});
    w.notifyListeners();
    expect(activity.working.firstOrNull, isNull);
    expect(activity.modelLabel('a'), isNull);
    activity.dispose();
    directory.dispose();
    w.dispose();
    await client.dispose();
  });
  test('late permitted directory load cannot return metadata after authority changes', () async {
    final client = RaftClient(
      origin: 'https://fixture.invalid',
      sessionStore: MemorySessionStore(),
    )..user = RaftRecord({'id': 'u'});
    client.selectServer('s');
    final w = _Workspace(client)
      ..server = RaftRecord({'id': 's', 'role': 'owner'})
      ..pendingAgents = Completer<dynamic>();
    final directory = MessageReferenceDirectory(w), old = w.pendingAgents!;
    w.server = RaftRecord({'id': 's', 'role': 'guest'});
    w.notifyListeners();
    old.complete([
      {'id': 'a', 'name': 'Private agent', 'model': 'private-model'},
    ]);
    await Future<void>.delayed(Duration.zero);
    expect(directory.agents, isEmpty);
    expect(directory.references, isEmpty);
    directory.dispose();
    w.dispose();
    await client.dispose();
  });
  testWidgets('font and all three appearance controls mutate scoped state', (
    t,
  ) async {
    final store = PersonalPresentationStore(storage: _Storage());
    await store.bind('https://fixture.invalid', 'u');
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: RaftAppearanceSection(
              appearance: const RaftAppearance(),
              onAppearance: (_) {},
              presentation: store,
            ),
          ),
        ),
      ),
    );
    await t.ensureVisible(find.text('Large'));
    await t.tap(find.text('Large'));
    await t.pumpAndSettle();
    expect(store.value.fontSize, 16);
    expect(
      t.widget<RaftMessageTile>(find.byType(RaftMessageTile)).bodyFontSize,
      18,
    );
    expect(
      t.widget<RaftMessageBody>(find.byType(RaftMessageBody)).fontSize,
      18,
    );
    for (final name in [
      'appearance-live-activity',
      'appearance-agent-model',
      'appearance-sender-description',
      'appearance-hide-empty',
    ]) {
      final finder = find.byKey(ValueKey(name));
      await t.ensureVisible(finder);
      await t.tap(finder);
      await t.pumpAndSettle();
    }
    expect(store.value.liveActivity, isFalse);
    expect(store.value.modelName, isFalse);
    expect(store.value.showSenderDescription, isFalse);
    expect(store.value.hideEmptySections, isTrue);
    final old = t
        .widget<RaftSwitch>(
          find.byKey(const ValueKey('appearance-agent-model')),
        )
        .onChanged!;
    await store.bind('https://fixture.invalid', 'next');
    old(false);
    expect(store.value.modelName, isTrue);
    expect(store.value.showSenderDescription, isTrue);
    await t.pumpWidget(const SizedBox());
    await store.writes;
    store.dispose();
  });

  test('showSenderDescription persists per account, defaults to true, and upgrades legacy stored JSON', () async {
    final storage = _Storage();
    final legacyKey = PersonalPresentationStore(storage: storage)
        .scopeKey('https://fixture.invalid', 'legacy')!;
    storage.values[legacyKey] = jsonEncode({
      'font': 'lg',
      'liveActivity': false,
      'modelName': false,
      'hideEmptySections': true,
    });

    final store = PersonalPresentationStore(storage: storage);
    await store.bind('https://fixture.invalid', 'legacy');
    expect(store.value.showSenderDescription, isTrue);
    expect(store.value.font, 'lg');
    expect(store.value.liveActivity, isFalse);
    expect(store.value.modelName, isFalse);
    expect(store.value.hideEmptySections, isTrue);

    await store.bind('https://fixture.invalid', 'u1');
    expect(store.value.showSenderDescription, isTrue);
    expect(store.update(store.key, showSenderDescription: false), isTrue);
    await store.writes;

    // Account u2 keeps default true; reopening u1 restores false.
    final reopened = PersonalPresentationStore(storage: storage);
    await reopened.bind('https://fixture.invalid', 'u2');
    expect(reopened.value.showSenderDescription, isTrue);
    await reopened.bind('https://fixture.invalid', 'u1');
    expect(reopened.value.showSenderDescription, isFalse);
    await reopened.writes;
    store.dispose();
    reopened.dispose();
  });

  testWidgets('messageSenderSubtitle trims/falls back blank descriptions and hides member/agent descriptions when off, '
      'keeping external bridge labels and same-server Guest labels', (t) async {
    final client = RaftClient(
      origin: 'https://fixture.invalid',
      sessionStore: MemorySessionStore(),
    )..user = RaftRecord({'id': 'u'});
    client.selectServer('s');
    final w = _Workspace(client)
      ..server = RaftRecord({'id': 's', 'role': 'owner'})
      ..members = [
        {
          'userId': 'h1',
          'name': 'Ada',
          'description': '  Systems lead  ',
          'role': 'admin',
        },
        {'userId': 'h2', 'name': 'Bo', 'description': '   '},
        {
          'userId': 'h3',
          'name': 'Gus',
          'description': 'External partner',
          'role': 'guest',
        },
      ];
    final directory = MessageReferenceDirectory(w);
    final store = PersonalPresentationStore(storage: _Storage());
    try {
      await t.pump();
      await store.bind(client.origin, 'u');

      final agentMsg = RaftMessage({
        'id': 'm1',
        'senderId': 'a',
        'senderType': 'agent',
        'senderDescription': '  Builds releases  ',
      });
      final humanAdminMsg = RaftMessage({
        'id': 'm2',
        'senderId': 'h1',
        'senderType': 'human',
        'senderDescription': 'Fallback admin',
      });
      final humanBlankDirMsg = RaftMessage({
        'id': 'm3',
        'senderId': 'h2',
        'senderType': 'human',
        'senderDescription': '  Designer  ',
      });
      final humanGuestMsg = RaftMessage({
        'id': 'm4',
        'senderId': 'h3',
        'senderType': 'human',
        'senderDescription': 'External partner',
      });
      final externalMsg = RaftMessage({
        'id': 'm5',
        'senderId': 'ext',
        'senderType': 'external_projection',
        'externalAuthor': {'provider': 'slack', 'displayName': 'Slack user'},
      });
      const agentIdentity = AgentPresentationIdentity(
        id: 'a',
        status: 'active',
        description: '   ',
      );

      late BuildContext ctx;
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: PersonalPresentationScope(
            store: store,
            child: Builder(
              builder: (context) {
                ctx = context;
                return const SizedBox();
              },
            ),
          ),
        ),
      );

      // Blank directory descriptions trim and fall back to message.senderDescription.
      expect(
        messageSenderSubtitle(
          ctx,
          workspace: w,
          directory: directory,
          message: agentMsg,
          agent: agentIdentity,
        ),
        'Builds releases',
      );
      expect(
        messageSenderSubtitle(
          ctx,
          workspace: w,
          directory: directory,
          message: humanAdminMsg,
          agent: null,
        ),
        'Systems lead',
      );
      expect(
        messageSenderSubtitle(
          ctx,
          workspace: w,
          directory: directory,
          message: humanBlankDirMsg,
          agent: null,
        ),
        'Designer',
      );
      expect(
        messageSenderSubtitle(
          ctx,
          workspace: w,
          directory: directory,
          message: humanGuestMsg,
          agent: null,
        ),
        'External partner',
      );
      expect(
        messageSenderSubtitle(
          ctx,
          workspace: w,
          directory: directory,
          message: externalMsg,
          agent: null,
        ),
        'slack',
      );
      expect(
        store.value.visibleDescription('  Systems lead  '),
        'Systems lead',
      );

      store.update(store.key, showSenderDescription: false);
      await t.pump();

      expect(
        messageSenderSubtitle(
          ctx,
          workspace: w,
          directory: directory,
          message: agentMsg,
          agent: agentIdentity,
        ),
        isNull,
      );
      // Non-guest role (admin) does NOT leak when descriptions are hidden.
      expect(
        messageSenderSubtitle(
          ctx,
          workspace: w,
          directory: directory,
          message: humanAdminMsg,
          agent: null,
        ),
        isNull,
      );
      expect(
        messageSenderSubtitle(
          ctx,
          workspace: w,
          directory: directory,
          message: humanBlankDirMsg,
          agent: null,
        ),
        isNull,
      );
      // Same-server Guest label and external bridge labels stay visible.
      expect(
        messageSenderSubtitle(
          ctx,
          workspace: w,
          directory: directory,
          message: humanGuestMsg,
          agent: null,
        ),
        'Guest',
      );
      expect(
        messageSenderSubtitle(
          ctx,
          workspace: w,
          directory: directory,
          message: externalMsg,
          agent: null,
        ),
        'slack',
      );
      expect(store.value.visibleDescription('  Systems lead  '), '');

      await t.pumpWidget(const SizedBox());
    } finally {
      directory.dispose();
      w.dispose();
      await client.dispose();
      await store.writes;
      store.dispose();
    }
  });

  testWidgets(
    'mounted sidebar hides both human DM and Agent row descriptions live when showSenderDescription turns off',
    (t) async {
      final (w, api) = await pageFixture(t);
      api.routes['GET /announcements/active'] = (_) => {'announcements': []};
      api.routes['GET /agents'] = (_) => [
        {
          'id': 'agent-1',
          'name': 'Cindy',
          'displayName': 'Cindy',
          'description': '  Agent release helper  ',
          'runtime': 'codex',
          'status': 'active',
          'activity': 'idle',
          'serverId': 's1',
        },
      ];
      w.dms = [
        RaftChannel({
          'id': 'dm-human',
          'type': 'dm',
          'peerType': 'human',
          'peerId': 'u2',
          'name': 'Ada',
          'peerDisplayName': 'Ada',
          'peerDescription': '  Human systems lead  ',
          'joined': true,
        }),
      ];
      w.sidebarOrder = {
        'pinned': [
          {'kind': 'agent', 'id': 'agent-1'},
        ],
      };
      final store = PersonalPresentationStore(storage: _Storage());
      await store.bind(w.client.origin, w.client.user?.id);
      t.view.physicalSize = const Size(1280, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);

      try {
        await t.pumpWidget(
          MaterialApp(
            theme: raftTheme(),
            home: withAppServices(
              WorkspaceView(
                controller: w,
                presentation: store,
                appearance: const RaftAppearance(),
                onAppearance: (_) async {},
                onLogout: () async {},
              ),
            ),
          ),
        );
        await t.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('sidebar-channel-dm-human')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('sidebar-agent:agent-1')),
          findsOneWidget,
        );
        expect(find.text('Human systems lead'), findsOneWidget);
        expect(find.text('Agent release helper'), findsOneWidget);

        store.update(store.key, showSenderDescription: false);
        await t.pumpAndSettle();

        expect(find.text('Human systems lead'), findsNothing);
        expect(find.text('Agent release helper'), findsNothing);

        store.update(store.key, showSenderDescription: true);
        await t.pumpAndSettle();

        expect(find.text('Human systems lead'), findsOneWidget);
        expect(find.text('Agent release helper'), findsOneWidget);

        await t.pumpWidget(const SizedBox());
      } finally {
        await store.writes;
        store.dispose();
      }
    },
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  testWidgets(
    'ComposerSendKeySetting registers send-with anchor and still resets error on logout after an earlier server switch',
    (t) async {
      final (w, a) = (await t.runAsync(() => integFixture('owner')))!;
      addTearDown(w.dispose);
      a.routes['PATCH /auth/me'] = (_) =>
          const IntegReply(400, {'error': 'bad_request'});
      final anchors = SettingsAnchorRegistry();
      addTearDown(anchors.dispose);

      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Scaffold(
            body: SettingsAnchorScope(
              registry: anchors,
              child: ComposerSendKeySetting(client: w.client),
            ),
          ),
        ),
      );
      await t.pump();

      // Consume the first whenWorkspaceEnds callback via a server switch.
      w.client.selectServer('s2');
      await t.pump();

      expect(find.byType(RaftSettingsAnchor), findsOneWidget);
      await t.tap(find.text('Ctrl+Enter'));
      await t.pumpAndSettle();
      expect(
        find.text('Couldn’t change how messages send. Try again.'),
        findsOneWidget,
      );

      // Logout after an earlier server switch must still clear the stale error.
      await t.runAsync(() => w.client.logout());
      await t.pumpAndSettle();
      expect(
        find.text('Couldn’t change how messages send. Try again.'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'Appearance section registers all appearance anchors, jumps to them, and fits narrow 2x text scale',
    (t) async {
      final (w, _) = (await t.runAsync(() => integFixture('owner')))!;
      addTearDown(w.dispose);
      final store = PersonalPresentationStore(storage: _Storage());
      addTearDown(store.dispose);
      await store.bind('https://fixture.invalid', 'u');
      final anchors = SettingsAnchorRegistry();
      addTearDown(anchors.dispose);
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);

      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(dark: true),
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(390, 844),
              textScaler: TextScaler.linear(2.0),
            ),
            child: Scaffold(
              body: SettingsAnchorScope(
                registry: anchors,
                child: SingleChildScrollView(
                  child: RaftAppearanceSection(
                    appearance: const RaftAppearance(),
                    onAppearance: (_) {},
                    presentation: store,
                    keyboard: ComposerSendKeySetting(client: w.client),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await t.pump();

      final ids = t
          .widgetList<RaftSettingsAnchor>(find.byType(RaftSettingsAnchor))
          .map((a) => a.id)
          .toSet();
      expect(
        ids,
        containsAll([
          'message-font-size',
          'live-agent-activity',
          'show-agent-model',
          'show-sender-description',
          'hide-empty-sidebar-sections',
          'send-with',
        ]),
      );
      anchors.jump('show-sender-description', fromKeyboard: true);
      await t.pump();
      await t.pump(const Duration(milliseconds: 200));
      final descAnchor = find.byWidgetPredicate(
        (w) => w is RaftSettingsAnchor && w.id == 'show-sender-description',
      );
      expect(
        t
            .widget<Focus>(
              find
                  .descendant(of: descAnchor, matching: find.byType(Focus))
                  .first,
            )
            .focusNode!
            .hasFocus,
        isTrue,
      );
      anchors.jump('send-with', fromKeyboard: true);
      await t.pump();
      await t.pump(const Duration(milliseconds: 200));
      final sendAnchor = find.byWidgetPredicate(
        (w) => w is RaftSettingsAnchor && w.id == 'send-with',
      );
      expect(
        t
            .widget<Focus>(
              find
                  .descendant(of: sendAnchor, matching: find.byType(Focus))
                  .first,
            )
            .focusNode!
            .hasFocus,
        isTrue,
      );
      await t.pump(const Duration(seconds: 2));
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'accepted real work summary hides on preference change and immediate authority revocation',
    (t) async {
      final client = RaftClient(
        origin: 'https://fixture.invalid',
        sessionStore: MemorySessionStore(),
      )..user = RaftRecord({'id': 'u'});
      client.selectServer('s');
      final w = _Workspace(client)
        ..agents = [
          {'id': 'a', 'name': 'Cindy', 'avatarUrl': 'pixel:cat'},
        ]
        ..server = RaftRecord({'id': 's', 'role': 'owner'});
      final directory = MessageReferenceDirectory(w);
      await t.pump();
      final activities = ChatAgentPresentation(w, directory);
      final store = PersonalPresentationStore(storage: _Storage());
      await store.bind(client.origin, 'u');
      activities.event(
        const RaftEvent('agent:activity', {
          'agentId': 'a',
          'activity': 'working',
          'detail': 'Public fixture work',
        }),
      );
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Scaffold(
            body: Align(
              alignment: Alignment.topRight,
              child: NativeWorkingAgentsSummary(
                activities: activities,
                presentation: store,
                origin: client.origin,
                onOpenAgent: (_) {},
              ),
            ),
          ),
        ),
      );
      // The summary is the agent's face (pixel artwork, not the bot glyph)
      // and a count, named by the full sentence; it is not the live bar.
      expect(find.bySemanticsLabel('1 agent working'), findsOneWidget);
      expect(
        t.widget<RaftPixelAvatar>(find.byType(RaftPixelAvatar)).avatarKey,
        'cat',
      );
      expect(find.byKey(const Key('live-agent-activity-bar')), findsNothing);
      expect(find.text('Public fixture work'), findsNothing);
      store.update(store.key, liveActivity: false);
      await t.pump();
      expect(find.byKey(const Key('working-agents-summary')), findsNothing);
      store.update(store.key, liveActivity: true);
      await t.pump();
      expect(find.byKey(const Key('working-agents-summary')), findsOneWidget);
      w.server = RaftRecord({'id': 's', 'role': 'guest'});
      w.notifyListeners();
      await t.pump();
      expect(find.byKey(const Key('working-agents-summary')), findsNothing);
      await t.pumpWidget(const SizedBox());
      activities.dispose();
      directory.dispose();
      w.dispose();
      await client.dispose();
      await store.writes;
      store.dispose();
    },
  );
}
