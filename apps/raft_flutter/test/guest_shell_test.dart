// Web v1.45 Guest shell (#triage:#551) on the real app: a Guest bound to one
// channel has no navigation sidebar (shellRouteLayout `guestHidesSidebar`),
// a Saved rail entry selected on /saved in place of Chat (LeftRail
// `guestSaved`), Saved in the phone server tab (MobileServerTab), and its
// channel as the phone's Home under the tab bar (isGuestHomePath). A
// member's shell stays as it was.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/platform/desktop_title_bar.dart';
import 'package:raft_ui/raft_ui.dart';

import 'app_global_server_selector_test.dart' show RootFixture;
import 'support/server_tab.dart';

const _bar = Key('workspace-mobile-navigation');
const _back = Key('mobile-detail-back');
const _sidebarSaved = Key('nav-saved');
const _railSaved = ValueKey('rail-saved');

Future<RootFixture> _mount(
  WidgetTester t, {
  required String role,
  required double width,
  String uri = '/s/alpha',
}) async {
  final f = RootFixture();
  f.servers[0] = {...f.servers[0], 'role': role};
  await f.mount(t, 'light', width, uri: Uri.parse(uri));
  await _settle(t, f);
  return f;
}

Future<void> _settle(WidgetTester t, RootFixture f) async {
  await f.flush(t);
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

String _path(WidgetTester t, RootFixture f) =>
    f.router(t).currentConfiguration.path;

String _railSelected(WidgetTester t) =>
    t.widget<RaftWorkspaceRail>(find.byType(RaftWorkspaceRail)).selected;

void main() {
  tearDownAll(() => DesktopTitleBarController.platform.state.dispose());

  group('desktop', () {
    testWidgets('a guest has no sidebar; Saved is its own rail entry', (
      t,
    ) async {
      final f = await _mount(
        t,
        role: 'guest',
        width: 1280,
        uri: '/s/alpha/channel/ca',
      );
      expect(find.byKey(_sidebarSaved), findsNothing);
      expect(find.text('general-a'), findsWidgets);
      expect(find.byKey(_railSaved), findsOneWidget);
      expect(_railSelected(t), 'chat');
      await t.tap(find.byKey(_railSaved));
      await _settle(t, f);
      expect(_path(t, f), '/s/alpha/saved');
      // Saved is selected in place of Chat, and still has no sidebar.
      expect(_railSelected(t), 'saved');
      expect(find.byKey(_sidebarSaved), findsNothing);
      await f.close(t);
    });

    testWidgets('a member keeps the sidebar Saved row and no Saved rail', (
      t,
    ) async {
      final f = await _mount(t, role: 'member', width: 1280);
      expect(find.byKey(_sidebarSaved), findsOneWidget);
      expect(find.byKey(_railSaved), findsNothing);
      await t.tap(find.byKey(_sidebarSaved));
      await _settle(t, f);
      expect(_path(t, f), '/s/alpha/saved');
      // A member's Saved is part of Chat.
      expect(_railSelected(t), 'chat');
      expect(find.byKey(_sidebarSaved), findsOneWidget);
      await f.close(t);
    });
  });

  group('phone', () {
    testWidgets('a guest lands in its channel, the Home tab, without Back', (
      t,
    ) async {
      final f = await _mount(t, role: 'guest', width: 390);
      expect(_path(t, f), '/s/alpha/channel/ca');
      expect(find.byKey(_bar), findsOneWidget);
      expect(t.widget<RaftMobileNav>(find.byKey(_bar)).selectedId, 'chat');
      expect(find.byKey(_back), findsNothing);
      expect(find.byKey(_sidebarSaved), findsNothing);
      await f.close(t);
    });

    testWidgets('a guest opens Saved from the server tab and Back is Home', (
      t,
    ) async {
      final f = await _mount(t, role: 'guest', width: 390);
      await openServerPopover(t, flush: f.flush);
      expect(find.byKey(serverPageKey('saved')), findsOneWidget);
      expect(find.byKey(serverPageKey('settings')), findsOneWidget);
      // Saved comes before Settings, as on Web.
      expect(
        t.getTopLeft(find.byKey(serverPageKey('saved'))).dx,
        lessThan(t.getTopLeft(find.byKey(serverPageKey('settings'))).dx),
      );
      await t.tap(find.byKey(serverPageKey('saved')));
      await _settle(t, f);
      expect(_path(t, f), '/s/alpha/saved');
      // A pushed page: Back, no tab bar.
      expect(find.byKey(_bar), findsNothing);
      expect(await t.binding.handlePopRoute(), isTrue);
      await _settle(t, f);
      expect(_path(t, f), '/s/alpha/channel/ca');
      expect(find.byKey(_bar), findsOneWidget);
      expect(find.byKey(_back), findsNothing);
      await f.close(t);
    });

    testWidgets('a guest\'s Home tab goes back into its channel', (t) async {
      final f = await _mount(t, role: 'guest', width: 390);
      await t.tap(find.byKey(const Key('mobile-tab-tasks')));
      await _settle(t, f);
      expect(_path(t, f), '/s/alpha/tasks');
      await t.tap(find.byKey(const Key('mobile-tab-home')));
      await _settle(t, f);
      expect(_path(t, f), '/s/alpha/channel/ca');
      expect(t.widget<RaftMobileNav>(find.byKey(_bar)).selectedId, 'chat');
      await f.close(t);
    });

    testWidgets('a member keeps the Home list and a pushed channel', (t) async {
      final f = await _mount(t, role: 'member', width: 390);
      expect(_path(t, f), '/s/alpha');
      expect(find.byKey(_sidebarSaved), findsOneWidget);
      await openServerPopover(t, flush: f.flush);
      expect(find.byKey(serverPageKey('saved')), findsNothing);
      await f.close(t);
    });
  });
}
