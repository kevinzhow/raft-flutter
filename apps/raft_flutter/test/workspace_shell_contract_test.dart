import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/personal_presentation.dart';
import 'package:raft_flutter/data/raft_location.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/data/workspace_entity_directory.dart';
import 'package:raft_flutter/features/workspace_view.dart';
import 'package:raft_flutter/features/source_feedback_view.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_ui/test_themes.dart';

import 'workspace_source_location_contract_test.dart' show pageFixture, frames;
import 'flutter_test_config.dart' show leakDebt;
import 'support/app_services_fixture.dart';

// Source 26f77ef LeftRail649–771 + Sidebar922–1019/3840–3848/4554–4561.
// Every test mounts WorkspaceView and activates real product handlers.
Future<void> mountShell(
  WidgetTester t,
  WorkspaceController w,
  bool dark, {
  double width = 1280,
  PersonalPresentationStore? presentation,
}) async {
  t.view.physicalSize = Size(width, 800);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      theme: raftTheme(dark: dark),
      home: withAppServices(
        WorkspaceView(
          controller: w,
          appearance: RaftAppearance(),
          onAppearance: (_) async {},
          onLogout: () async {},
          presentation: presentation,
        ),
      ),
    ),
  );
  await frames(t, () {});
  await t.pumpAndSettle();
}

Future<void> openHelp(WidgetTester t) async {
  await t.tap(find.byKey(const Key('rail-help')));
  await t.pumpAndSettle();
  expect(find.byType(RaftMenuPanel), findsOneWidget);
}

Future<void> retire(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pumpAndSettle();
  expect(t.takeException(), isNull);
}

void main() {
  // Leak debt (other): see docs/development.md, Leak tracking.
  leakDebt(const ['ValueNotifier<bool>']);
  for (final dark in raftThemeMatrix([false, true])) {
    testWidgets(
      '[K08a] ${dark ? 'dark' : 'light'} native owner keeps global actions and five rail entries; guest hides directory',
      (t) async {
        final (w, api) = await pageFixture(t, section: 'chat');
        api.routes['GET /agents'] = (_) => [];
        api.routes['GET /servers/s1/members'] = (_) => [];
        await mountShell(t, w, dark);
        for (final id in [
          'chat',
          'activity',
          'tasks',
          'members',
          'computers',
        ]) {
          expect(find.byKey(ValueKey('rail-$id')), findsOneWidget);
        }
        final topBar = find.byType(RaftWorkspaceTopBar);
        expect(topBar, findsOneWidget);
        expect(t.getRect(topBar), const Rect.fromLTWH(0, 0, 1280, 44));
        expect(find.byType(RaftChatSidebarHeading), findsNothing);
        expect(find.byKey(const Key('topbar-workspace')), findsOneWidget);
        expect(find.byKey(const Key('rail-workspace')), findsNothing);
        expect(find.byKey(const Key('rail-search')), findsNothing);
        expect(find.byKey(const Key('account-navigation')), findsNothing);
        expect(find.byType(PopupMenuButton<String>), findsNothing);
        final search = t.getRect(find.byKey(const ValueKey('topbar-search'))),
            chat = t.getRect(find.byKey(const ValueKey('rail-chat'))),
            activity = t.getRect(find.byKey(const ValueKey('rail-activity')));
        expect(search.top, 4.5);
        expect(search.height, 34);
        // Web v1.24 uses the AppRail first-child fine-pointer recipe here.
        expect(chat, const Rect.fromLTWH(6, 50, 36, 36));
        expect(activity, const Rect.fromLTWH(6, 90, 36, 36));
        w.server = RaftRecord({...w.server!.json, 'role': 'guest'});
        w.notifyListeners();
        await frames(t, () {});
        expect(find.byKey(const ValueKey('rail-members')), findsNothing);
        expect(find.byKey(const ValueKey('rail-computers')), findsNothing);
        for (final id in ['chat', 'activity', 'tasks']) {
          expect(find.byKey(ValueKey('rail-$id')), findsOneWidget);
        }
        expect(find.byKey(const Key('topbar-search')), findsOneWidget);
        expect(find.byKey(const Key('topbar-workspace')), findsOneWidget);
        await retire(t);
      },
      variant: TargetPlatformVariant({TargetPlatform.linux}),
    );
    testWidgets(
      '[K08b] ${dark ? 'dark' : 'light'} real Help opens resources and Feedback/About publish scoped settings paths',
      (t) async {
        final (w, api) = await pageFixture(t, section: 'chat');
        api.routes['GET /agents'] = (_) => [];
        api.routes['GET /servers/s1/members'] = (_) => [];
        await mountShell(t, w, dark);
        final before = w.navigation.entries.length;
        final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: const Offset(1200, 20));
        await mouse.moveTo(t.getCenter(find.byKey(const Key('rail-help'))));
        await t.pumpAndSettle();
        for (final label in [
          'Raft documentation',
          'Get the app',
          'Feedback',
          'Join community',
        ]) {
          expect(
            find.descendant(
              of: find.byType(RaftMenuPanel),
              matching: find.text(label),
            ),
            findsOneWidget,
          );
        }
        expect(w.navigation.entries.length, before);
        final menu = t.getRect(find.byType(RaftMenuPanel)),
            help = t.getRect(find.byKey(const Key('rail-help')));
        expect(menu.width, 320);
        expect(menu.left, help.right + 8);
        await mouse.moveTo(t.getCenter(find.text('Feedback').last));
        await t.tap(
          find.descendant(
            of: find.byType(RaftMenuPanel),
            matching: find.text('Feedback'),
          ),
        );
        await t.pumpAndSettle();
        expect(w.location.toString(), '/s/demo/settings/feedback');
        expect(find.byType(SourceFeedbackView), findsOneWidget);
        expect(w.navigation.entries.length, before + 1);
        await mouse.moveTo(const Offset(1200, 20));
        await mouse.removePointer();
        await openHelp(t);
        // Source LeftRail: the unseen announcement marks the entry itself.
        expect(find.byKey(const Key('help-mobile-app-badge')), findsOneWidget);
        await t.tap(
          find.descendant(
            of: find.byType(RaftMenuPanel),
            matching: find.text('Get the app'),
          ),
        );
        await t.pumpAndSettle();
        expect(w.location.toString(), '/s/demo/settings/about');
        expect(find.byType(RaftMenuPanel), findsNothing);
        expect(w.navigation.entries.length, before + 2);
        // Once the announcement is seen, Get the app still opens About.
        await openHelp(t);
        await t.tap(
          find.descendant(
            of: find.byType(RaftMenuPanel),
            matching: find.text('Feedback'),
          ),
        );
        await t.pumpAndSettle();
        expect(w.location.toString(), '/s/demo/settings/feedback');
        await openHelp(t);
        expect(find.byKey(const Key('help-mobile-app-badge')), findsNothing);
        await t.tap(
          find.descendant(
            of: find.byType(RaftMenuPanel),
            matching: find.text('Get the app'),
          ),
        );
        await t.pumpAndSettle();
        expect(w.location.toString(), '/s/demo/settings/about');
        await retire(t);
      },
      variant: TargetPlatformVariant({TargetPlatform.linux}),
    );
    testWidgets(
      '[K08f] ${dark ? 'dark' : 'light'} Help in already joined Community pushes Home without joining or clearing its draft',
      (t) async {
        final (w, api) = await pageFixture(
          t,
          section: 'chat',
          serverSlug: 'community',
        );
        w.servers = [w.server!];
        w.drafts['c1'] = 'Retain joined community editor';
        api.routes['GET /agents'] = (_) => [];
        api.routes['GET /servers/s1/members'] = (_) => [];
        await mountShell(t, w, dark);
        final before = w.navigation.entries.length;
        await openHelp(t);
        await t.tap(
          find.descendant(
            of: find.byType(RaftMenuPanel),
            matching: find.text('Join community'),
          ),
        );
        await frames(t, () {});
        await t.pumpAndSettle();
        expect(w.location.toString(), '/s/community');
        expect(w.navigation.entries.length, before + 1);
        expect(w.drafts['c1'], 'Retain joined community editor');
        expect(
          api.calls.where((r) => r.path == '/servers/join-community'),
          isEmpty,
        );
        await retire(t);
      },
      variant: TargetPlatformVariant({TargetPlatform.linux}),
    );
    testWidgets(
      '[K08d] ${dark ? 'dark' : 'light'} browser/native empty-section defaults are off and persisted choice wins',
      (t) async {
        final (w, api) = await pageFixture(t, section: 'chat');
        api.routes['GET /agents'] = (_) => [];
        api.routes['GET /servers/s1/members'] = (_) => [];
        final presentation = PersonalPresentationStore(desktop: false);
        addTearDown(presentation.dispose);
        await mountShell(t, w, dark, presentation: presentation);
        expect(presentation.value.hideEmptySections, isFalse);
        expect(find.text('Drag channels or DMs here to pin'), findsOneWidget);
        final external = find.byKey(
          const ValueKey('sidebar-section-system:joint'),
        );
        expect(external, findsNothing);
        presentation.update(presentation.key, hideEmptySections: true);
        await t.pumpAndSettle();
        expect(find.text('Drag channels or DMs here to pin'), findsNothing);
        expect(external, findsNothing);
        final key = presentation.key;
        presentation.update(key, hideEmptySections: false);
        await presentation.writes;
        final native = PersonalPresentationStore(desktop: true);
        addTearDown(native.dispose);
        expect(native.value.hideEmptySections, isFalse);
        await native.bind(w.client.origin, w.client.user!.id);
        expect(
          native.value.hideEmptySections,
          isFalse,
          reason: 'the same saved user choice is restored on native clients',
        );
        await retire(t);
      },
      variant: TargetPlatformVariant({TargetPlatform.linux}),
    );
    testWidgets(
      '[K08e] ${dark ? 'dark' : 'light'} actual DM row has Source avatar, description, typography and input route',
      (t) async {
        final (w, api) = await pageFixture(t, section: 'chat');
        final dm = RaftChannel({
          'id': 'dm1',
          'name': 'Snapshot',
          'type': 'dm',
          'joined': true,
          'peerType': 'agent',
          'peerId': 'agent1',
          'peerName': 'Cindy',
          'peerDisplayName': 'Cindy',
          'peerDescription': 'Keeps release notes aligned.',
          'peerAvatarUrl': 'pixel:robot',
        });
        w.dms = [dm];
        w.conversationReads.unread['dm1'] = 5;
        api.routes['GET /agents'] = (_) => [];
        api.routes['GET /servers/s1/members'] = (_) => [];
        api.routes['GET /messages/channel/dm1'] = (_) => {
          'messages': [],
          'hasMore': false,
        };
        api.routes['POST /channels/dm1/read'] = (_) => {};
        await mountShell(t, w, dark);
        final row = find.byKey(const ValueKey('sidebar-channel-dm1'));
        final avatar = find.descendant(
          of: row,
          matching: find.byType(RaftAvatar),
        );
        expect(avatar, findsOneWidget);
        // AvatarSlot sidebar-list=2xs; pinned avatar recipe is size-[19px].
        expect(t.getSize(avatar), const Size(19, 19));
        final content = t.widget<RaftAvatarContent>(
          find.descendant(of: row, matching: find.byType(RaftAvatarContent)),
        );
        expect(content.pixelKey, 'robot');
        final control = find.descendant(
          of: row,
          matching: find.byType(RaftControl),
        );
        final sidebar = t.getRect(find.byKey(const Key('workspace-sidebar')));
        final rowBounds = t.getRect(row);
        expect(rowBounds.left, sidebar.left);
        expect(rowBounds.right, sidebar.right);
        expect(rowBounds.height, 34);
        expect(t.getRect(control), rowBounds);
        final title = t.widget<Text>(
          find.descendant(of: row, matching: find.text('Cindy')),
        );
        expect(title.style!.fontSize, 14);
        expect(title.style!.height, 22 / 14);
        expect(title.style!.fontWeight, FontWeight.w700);
        expect(
          title.style!.color,
          RaftTokens.of(t.element(row)).colors['foreground'],
        );
        expect(
          find.descendant(
            of: row,
            matching: find.text('Keeps release notes aligned.'),
          ),
          findsNothing,
        );
        api.routes['GET /agents'] = (_) => [
          {
            'id': 'agent1',
            'name': 'current-name',
            'displayName': 'Live Cindy',
            'description': 'Live description',
            'avatarUrl': null,
            'status': 'active',
            'runtime': 'fixture',
            'model': 'fixture',
          },
        ];
        await t.runAsync(
          () => w.entityDirectory.refresh(WorkspaceEntityKind.agents),
        );
        await frames(t, () {});
        await t.pumpAndSettle();
        expect(
          find.descendant(of: row, matching: find.text('Live Cindy')),
          findsOneWidget,
        );
        final desc = t.widget<Text>(
          find.descendant(of: row, matching: find.text('Live description')),
        );
        expect(desc.style!.fontSize, 13);
        expect(desc.style!.height, 18 / 13);
        expect(desc.style!.fontWeight, FontWeight.w400);
        expect(
          find.descendant(
            of: row,
            matching: find.text('Keeps release notes aligned.'),
          ),
          findsNothing,
        );
        expect(
          t
              .widget<RaftAvatarContent>(
                find.descendant(
                  of: row,
                  matching: find.byType(RaftAvatarContent),
                ),
              )
              .pixelKey,
          isNull,
          reason: 'the live agent clears the discovery avatar',
        );
        await t.tap(row);
        await frames(t, () {});
        await t.pumpAndSettle();
        expect(w.location.route, RaftRoute.dm);
        expect(w.location.entityId, 'dm1');
        expect(w.channel!.id, 'dm1');
        await retire(t);
      },
      variant: TargetPlatformVariant({TargetPlatform.linux}),
    );
  }
}
