// The mounted production gate is enabled with
// --dart-define=RAFT_WORKSPACE_TABS=true for these routing regressions.
import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_flutter/workspace/workspace_shell.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/source_channel_files_store.dart';
import 'package:raft_flutter/features/source_channel_files_actions.dart';
import 'package:raft_flutter/features/thread_object_window.dart';
import 'package:raft_flutter/workspace/page_object.dart';
import 'package:raft_flutter/features/artifacts/artifact_place.dart';
import 'package:raft_flutter/features/artifacts/artifact_models.dart';
import 'package:raft_flutter/workspace/workspace_panes.dart';
import 'package:raft_flutter/data/raft_location.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/management_support.dart';
import 'package:raft_flutter/features/channel_side_web_preview.dart';
import 'package:raft_flutter/features/channel_side_flags.dart';
import 'package:raft_flutter/features/channel_side_area.dart';
import 'package:raft_flutter/features/channel_side_store.dart';
import 'package:raft_flutter/features/task_content_slot.dart';
import 'package:raft_flutter/workspace/workspace_object_routing.dart';

import 'channel_side_area_test.dart' show pumpArea;
import 'workspace_source_location_contract_test.dart'
    show pageFixture, mountPage;

Future<WorkspaceObjectRouting> mountRouting(
  WidgetTester t,
  WorkspaceController w,
) async {
  w.navigation.bind(
    'r1',
    RaftLocation.at(
      serverSlug: 'demo',
      route: RaftRoute.channel,
      entityId: 'c1',
    ),
  );
  final routing = (await t.runAsync(() async {
    final value = WorkspaceObjectRouting.of(w);
    // A mounted shell may already have evaluated before the test's routes.
    value.reevaluate();
    addTearDown(value.registerShell(visible: (_) => true));
    await Future<void>.delayed(const Duration(milliseconds: 30));
    return value;
  }))!;
  addTearDown(() async {
    await t.pump();
  });
  return routing;
}

void main() {
  testWidgets(
    'accepted thread retires legacy slot; declined thread preserves it',
    (t) async {
      final (w, api) = await pageFixture(t, section: 'chat');
      api.routes['POST /feature-flags/evaluate'] = (_) => {
        'evaluations': [
          {'key': 'workspace_tabs_v0', 'enabled': true},
        ],
      };
      final routing = await mountRouting(t, w);
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: WorkspaceShell(
            router: routing.router,
            enabled: true,
            register: routing.registerVisible,
            label: (_) => 'Thread',
            content: (_, state) => const Text('thread tab'),
            child: const Text('conversation'),
          ),
        ),
      );
      await t.runAsync(() async {
        openThreadReplies(
          t.element(find.text('conversation')),
          w,
          RaftMessage({'id': 'parent', 'channelId': 'c1'}),
        );
        await Future<void>.delayed(const Duration(milliseconds: 30));
      });
      final ref = ObjectRef('thread', {
        'parentMessageId': 'parent',
        'channelId': 'c1',
      });
      expect(
        WorkspaceObjectRouting.open(
          w,
          ref,
          const OpenOptions(source: OpenSource.conversation),
        ),
        false,
      );
      expect(w.location.thread, isNotNull);
      expect(
        WorkspaceObjectRouting.open(
          w,
          ref,
          const OpenOptions(source: OpenSource.conversation, asTab: true),
        ),
        true,
      );
      expect(routing.router.panes.tabs.values.single.ref.kind, 'thread');
      expect(w.location.thread, isNull);
      openThreadReplies(
        t.element(find.text('conversation')),
        w,
        RaftMessage({'id': 'parent', 'channelId': 'c1'}),
      );
      expect(w.location.thread, isNull);
      await t.pump();
      expect(find.text('thread tab'), findsOneWidget);
      final profile = ObjectRef('panel', {
        'panel': 'memberDetails',
        'channelId': 'c1',
        'memberType': 'user',
        'memberId': 'u1',
      });
      expect(
        WorkspaceObjectRouting.open(
          w,
          profile,
          const OpenOptions(source: OpenSource.conversation),
        ),
        false,
      );
    },
    skip: !const bool.fromEnvironment('RAFT_WORKSPACE_TABS'),
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );
  // PR #984 R1 B1 (Web ThreadHeadTabMenu): a thread opened as a tab retires
  // the legacy side panel only when it is that same thread, opened in front.
  testWidgets(
    'thread tab leaves an unrelated or background legacy thread open',
    (t) async {
      final (w, api) = await pageFixture(t, section: 'chat');
      api.routes['POST /feature-flags/evaluate'] = (_) => {
        'evaluations': [
          {'key': 'workspace_tabs_v0', 'enabled': true},
        ],
      };
      final routing = await mountRouting(t, w);
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: WorkspaceShell(
            router: routing.router,
            enabled: true,
            register: routing.registerVisible,
            label: (_) => 'Thread',
            content: (_, state) => const Text('thread tab'),
            child: const Text('conversation'),
          ),
        ),
      );
      Future<void> legacy(String id) => t.runAsync(() async {
        openThreadReplies(
          t.element(find.text('conversation')),
          w,
          RaftMessage({'id': id, 'channelId': 'c1'}),
        );
        await Future<void>.delayed(const Duration(milliseconds: 30));
      });
      ObjectRef thread(String id) =>
          ObjectRef('thread', {'parentMessageId': id, 'channelId': 'c1'});
      // 1. Legacy shows B; A opens as a tab in front: B stays.
      await legacy('parentB');
      expect(w.messageDomain.threadParentMessageId, 'parentB');
      expect(
        WorkspaceObjectRouting.open(
          w,
          thread('parentA'),
          const OpenOptions(source: OpenSource.conversation, asTab: true),
        ),
        true,
      );
      expect(w.messageDomain.threadParentMessageId, 'parentB');
      // 2. Legacy shows C; C opens as a background tab: C stays.
      await legacy('parentC');
      expect(w.messageDomain.threadParentMessageId, 'parentC');
      expect(
        WorkspaceObjectRouting.open(
          w,
          thread('parentC'),
          const OpenOptions(
            source: OpenSource.conversation,
            asTab: true,
            background: true,
          ),
        ),
        true,
      );
      expect(w.messageDomain.threadParentMessageId, 'parentC');
      await t.pumpWidget(const SizedBox());
    },
    skip: !const bool.fromEnvironment('RAFT_WORKSPACE_TABS'),
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );
  testWidgets(
    'R1 fileCanTab uses real preview eligibility',
    (t) async {
      final (w, _) = await pageFixture(t, section: 'chat');
      rememberServerFlag(
        w,
        'attachment_preview_enabled',
        true,
        pageIdentity(w),
      );
      final routing = await mountRouting(t, w);
      for (final name in ['notes.md', 'data.csv', 'index.HTML', 'index.htm']) {
        expect(
          routing.router.fileCanTab(
            ObjectRef('file', {
              'fileId': name,
              'file': <String, dynamic>{'filename': name},
            }),
            false,
          ),
          true,
          reason: name,
        );
      }
      expect(
        routing.router.fileCanTab(
          ObjectRef('file', {
            'fileId': 'image',
            'file': <String, dynamic>{
              'filename': 'photo.png',
              'mimeType': 'image/png',
            },
          }),
          true,
        ),
        true,
      );
    },
    skip: !const bool.fromEnvironment('RAFT_WORKSPACE_TABS'),
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );
  test('page identities reject malformed URL and empty App identity', () {
    final pages = PageObjects(desktop: true);
    expect(pages.key(ObjectRef('page', {'url': 123})), isNull);
    expect(
      pages.key(
        ObjectRef('page', {
          'app': {'clientId': ''},
        }),
      ),
      isNull,
    );
    pages.apps['https://example.org'] = (
      clientId: '',
      startUrl: 'https://example.org',
    );
    expect(
      pages.key(ObjectRef('page', {'url': 'https://example.org'})),
      'url:https://example.org/',
    );
  });
  testWidgets(
    'thread unread focus is passed when reusing shell tab',
    (t) async {
      final (w, api) = await pageFixture(t, section: 'chat');
      api.routes['POST /feature-flags/evaluate'] = (_) => {
        'evaluations': [
          {'key': 'workspace_tabs_v0', 'enabled': true},
        ],
      };
      final routing = await mountRouting(t, w);
      final model = routing.router.panes;
      final id = model.open(
        'channel:c1',
        ObjectRef('thread', {'parentMessageId': 'parent', 'channelId': 'c1'}),
      );
      w.messageDomain.threadSummaries['parent'] = {
        'firstUnreadMessageId': 'reply',
      };
      late BuildContext context;
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (c) {
              context = c;
              return const SizedBox();
            },
          ),
        ),
      );
      openThreadReplies(
        context,
        w,
        RaftMessage({'id': 'parent', 'channelId': 'c1'}),
        focusUnread: true,
      );
      expect(model.tabs[id]!.ref.fields['focusedMessageId'], 'reply');
      await t.pumpWidget(const SizedBox());
    },
    skip: !const bool.fromEnvironment('RAFT_WORKSPACE_TABS'),
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );
  // PR #982 R1 B1: an own-origin address outside /s/<slug> is declined
  // without throwing; a workspace address navigates and notifies the view.
  testWidgets(
    'own Raft page: non-workspace path declined, workspace path notifies',
    (t) async {
      final (w, _) = await pageFixture(t, section: 'chat');
      final routing = await mountRouting(t, w);
      final router = routing.router;
      for (final url in [
        'https://app.raft.build/',
        'https://app.raft.build/channels',
        'https://app.raft.build/docs',
      ]) {
        expect(router.openOwnPage(url), isFalse, reason: url);
      }
      var notified = 0;
      void count() => notified++;
      w.addListener(count);
      final next = RaftLocation.at(
        serverSlug: 'demo',
        route: RaftRoute.channel,
        entityId: 'c2',
      );
      expect(router.openOwnPage('https://app.raft.build$next'), isTrue);
      w.removeListener(count);
      expect(w.location.entityId, 'c2');
      expect(notified, greaterThan(0));
      await t.pumpWidget(const SizedBox());
    },
    skip: !const bool.fromEnvironment('RAFT_WORKSPACE_TABS'),
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );
  testWidgets(
    'New tab classifies own Raft and Artifact addresses',
    (t) async {
      final (w, _) = await pageFixture(t, section: 'chat');
      final routing = await mountRouting(t, w);
      final router = routing.router
        ..enabled = true
        ..registered = true;
      final opener = router.panes.open(
        'channel:c1',
        ObjectRef('newTab', {'id': 'new'}),
      );
      final options = OpenOptions(source: OpenSource.newTab, openerTab: opener);
      expect(
        router.openInShell(
          ObjectRef('page', {'url': 'https://app.raft.build/channels'}),
          options,
        ),
        false,
      );
      expect(router.panes.tabs.containsKey(opener), true);
      expect(
        router.openInShell(
          ObjectRef('page', {
            'url': 'https://artifacts.raft.build/pt_11111111-1111-4111-8111-111111111111/v/2',
          }),
          options,
        ),
        true,
      );
      expect(router.panes.tabs.values.single.ref.kind, 'artifact');
      expect(router.panes.tabs.values.single.ref.fields['version'], 2);
    },
    skip: !const bool.fromEnvironment('RAFT_WORKSPACE_TABS'),
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );
  testWidgets(
    'Files side panel opens in side pane despite focused split',
    (t) async {
      final (w, api) = await pageFixture(t, section: 'chat');
      api.routes['POST /feature-flags/evaluate'] = (_) => {
        'evaluations': [
          {'key': 'workspace_tabs_v0', 'enabled': true},
        ],
      };
      rememberServerFlag(
        w,
        'attachment_preview_enabled',
        true,
        pageIdentity(w),
      );
      final routing = await mountRouting(t, w);
      final model = routing.router.panes;
      final first = model.open(
        'channel:c1',
        ObjectRef('task', {'taskId': 'first'}),
      );
      final second = model.open(
        'channel:c1',
        ObjectRef('task', {'taskId': 'second'}),
      );
      final focused = model.move(
        second,
        PaneDrop.split('right', of: model.paneOf(first)!.id),
      );
      late BuildContext context;
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (c) {
              context = c;
              return const SizedBox();
            },
          ),
        ),
      );
      final actions = SourceChannelFilesActions(
        controller: w,
        authorized: (_) => true,
        context: () => context,
      );
      addTearDown(actions.dispose);
      await actions.preview(
        const SourceChannelFileEntry(
          {'id': 'file', 'filename': 'notes.md', 'mimeType': 'text/markdown'},
          'message',
          'c1',
          'c1',
          null,
          'channel',
          '',
        ),
      );
      final file = model.tabs.values.singleWhere(
        (tab) => tab.ref.kind == 'file',
      );
      expect(model.paneOf(file.id)!.id, model.paneOf(first)!.id);
      expect(model.paneOf(file.id)!.id, isNot(focused));
      await t.pumpWidget(const SizedBox());
    },
    skip: !const bool.fromEnvironment('RAFT_WORKSPACE_TABS'),
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );
  testWidgets(
    'R2 main conversation is not the side slot',
    (t) async {
      late BuildContext chat;
      final rig = await pumpArea(
        t,
        size: const Size(1600, 900),
        chat: Builder(
          builder: (c) {
            chat = c;
            return const SizedBox();
          },
        ),
      );
      rig.transport.routes['POST /feature-flags/evaluate'] = (_) => {
        'evaluations': [
          {'key': 'workspace_tabs_v0', 'enabled': true},
        ],
      };
      final routing = await mountRouting(t, rig.w);
      final model = routing.router.panes;
      final first = model.open(
        'channel:c1',
        ObjectRef('task', {'taskId': 'first'}),
      );
      final second = model.open(
        'channel:c1',
        ObjectRef('task', {'taskId': 'second'}),
      );
      final focused = model.move(
        second,
        PaneDrop.split('right', of: model.paneOf(first)!.id),
      );
      expect(focused, isNotNull);
      await openWorkspaceArtifact(
        chat,
        rig.w,
        const ArtifactLinkTarget('pt_11111111-1111-4111-8111-111111111111'),
      );
      final artifact = model.tabs.values.singleWhere(
        (tab) => tab.ref.kind == 'artifact',
      );
      expect(model.paneOf(artifact.id)!.id, focused);
      expect(insideChannelSideSlot(chat), false);
      rig.store.setCardOpen(ChannelSideCard.tasks, true);
      await t.pump();
      final slot = t.element(find.byKey(const Key('body-tasks')));
      expect(insideChannelSideSlot(slot), true);
      await openWorkspaceArtifact(
        slot,
        rig.w,
        const ArtifactLinkTarget('pt_22222222-2222-4222-8222-222222222222'),
      );
      final sideArtifact = model.tabs.values.singleWhere(
        (tab) =>
            tab.ref.fields['artifactId'] ==
            'pt_22222222-2222-4222-8222-222222222222',
      );
      expect(model.paneOf(sideArtifact.id)!.id, model.paneOf(first)!.id);
    },
    skip: !const bool.fromEnvironment('RAFT_WORKSPACE_TABS'),
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );
  testWidgets(
    'R3 shell callback and router survive authority switch',
    (t) async {
      final (w, _) = await pageFixture(t, section: 'chat');
      final routing = await mountRouting(t, w);
      final before = routing.router;
      w.server = null;
      expect(routing.router.visible('tab'), true);
      expect(routing.router, same(before));
      final stale = routing.registerShell(visible: (_) => false);
      final current = routing.registerShell(visible: (_) => true);
      stale();
      expect(routing.router.visible('tab'), true);
      current();
      expect(routing.router.visible('tab'), false);
      expect(routing.router.registered, false);
    },
    skip: !const bool.fromEnvironment('RAFT_WORKSPACE_TABS'),
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );
  testWidgets(
    'R4 New tab preserves opener for main App',
    (t) async {
      final (w, api) = await pageFixture(t, section: 'chat');
      final routing = await mountRouting(t, w);
      final earlyPages = routing.router.pages;
      await t.runAsync(() async {
        expect(earlyPages.desktop, false);
        await Future<void>.delayed(const Duration(milliseconds: 30));
      });
      api.routes['POST /feature-flags/evaluate'] = (_) => {
        'evaluations': [
          {'key': 'desktop_web_preview_view_v0', 'enabled': true},
        ],
      };
      await t.runAsync(() async {
        WebPreviewStore.of(w).platform = const WebPreviewPlatform(
          operatingSystem: 'macos',
        );
        ChannelSideFlags.of(w).changed(reevaluate: true);
        await Future<void>.delayed(const Duration(milliseconds: 30));
      });
      final router = routing.router
        ..enabled = true
        ..registered = true;
      router.pages.shownInMain.add('app');
      router.pages.apps['https://example.org'] = (
        clientId: 'app',
        startUrl: 'https://example.org',
      );
      final opener = router.panes.open(
        'channel:c1',
        ObjectRef('newTab', {'id': 'new'}),
      );
      expect(earlyPages.desktop, true);
      expect(
        router.openInShell(
          ObjectRef('page', {'url': 'https://example.org'}),
          OpenOptions(source: OpenSource.newTab, openerTab: opener),
        ),
        false,
      );
      expect(router.panes.tabs.containsKey(opener), true);
    },
    skip: !const bool.fromEnvironment('RAFT_WORKSPACE_TABS'),
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );
  testWidgets(
    'R5 channel task panel routes into shell',
    (t) async {
      final (w, api) = await pageFixture(t, section: 'chat');
      api.routes['POST /feature-flags/evaluate'] = (_) => {
        'evaluations': [
          {'key': 'workspace_tabs_v0', 'enabled': true},
          {'key': 'task_v2_conversations_v0', 'enabled': true},
        ],
      };
      final task = <String, dynamic>{
        'id': 't',
        'channelId': 'c1',
        'taskNumber': 1,
        'title': 'R1 panel task',
        'status': 'todo',
        'isLegacy': false,
        'conversationChannelId': 'task-conversation',
      };
      api.routes['GET /tasks/channel/c1'] = (_) => {
        'tasks': [task],
      };
      final routing = await mountRouting(t, w);
      addTearDown(() => t.pumpWidget(const SizedBox()));
      await mountPage(t, w, false, width: 1600, platform: TargetPlatform.linux);
      ChannelSideStore.of(w).setCardOpen(ChannelSideCard.tasks, true);
      await t.pump();
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await t.pumpAndSettle();
      expect(find.text('R1 panel task').hitTestable(), findsOneWidget);
      final before = w.location.uri;
      await t.tap(find.text('R1 panel task'));
      await t.pumpAndSettle();
      expect(
        routing.router.panes.tabs.values.any((tab) => tab.ref.kind == 'task'),
        true,
      );
      expect(w.location.uri, before);
      expect(routeTaskOpen(w, task, source: OpenSource.list), false);
      await t.pumpWidget(const SizedBox());
    },
    skip: !const bool.fromEnvironment('RAFT_WORKSPACE_TABS'),
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );
}
