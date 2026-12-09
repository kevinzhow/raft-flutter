// Web v1.45 Guest shell (#triage:#551) on the real app: a Guest bound to one
// channel has no navigation sidebar (shellRouteLayout `guestHidesSidebar`),
// a Saved rail entry selected on /saved in place of Chat (LeftRail
// `guestSaved`), Saved in the phone server tab (MobileServerTab), and its
// channel as the phone's Home under the tab bar (isGuestHomePath). A
// member's shell stays as it was.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/channel_access_loss.dart';
import 'package:raft_flutter/data/message_link_landing.dart';
import 'package:raft_flutter/data/raft_location.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/artifacts/artifact_models.dart';
import 'package:raft_flutter/features/channel_artifact_place.dart';
import 'package:raft_flutter/features/channel_side_cards.dart';
import 'package:raft_flutter/features/channel_side_store.dart';
import 'package:raft_flutter/platform/desktop_title_bar.dart';
import 'package:raft_ui/raft_ui.dart';

import 'app_global_server_selector_test.dart' show RootFixture;
import 'flutter_test_config.dart' show leakDebt;
import 'support/server_tab.dart';

const _bar = Key('workspace-mobile-navigation');
const _back = Key('mobile-detail-back');
const _sidebarSaved = Key('nav-saved');
const _railSaved = ValueKey('rail-saved');
const _noChannel = Key('guest-no-channel');
const _mobileHome = Key('workspace-mobile-home');

Future<RootFixture> _mount(
  WidgetTester t, {
  required String role,
  required double width,
  String uri = '/s/alpha',
  void Function(RootFixture)? setup,
  Map<String, Object> preferences = const {},
}) async {
  final f = RootFixture();
  f.servers[0] = {...f.servers[0], 'role': role};
  setup?.call(f);
  await f.mount(
    t,
    'light',
    width,
    uri: Uri.parse(uri),
    preferences: preferences,
  );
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
  // The Files card's store outlives its test (the same debt as
  // channel_side_toggles_test.dart).
  leakDebt(const ['SourceChannelFilesStore']);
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

    // Web surfaces.ts TAB_HOMES.chat alwaysHomeFor "guest": a Guest's Chat
    // always lands on its Home (its channel), never on a remembered place.
    for (final via in [
      <String>[],
      ['rail-tasks'],
    ]) {
      testWidgets(
        'a guest\'s Chat after Saved${via.map((v) => ' → $v').join()} '
        'goes back to its channel',
        (t) async {
          final f = await _mount(
            t,
            role: 'guest',
            width: 1280,
            uri: '/s/alpha/channel/ca',
          );
          await t.tap(find.byKey(_railSaved));
          await _settle(t, f);
          expect(_path(t, f), '/s/alpha/saved');
          for (final key in via) {
            await t.tap(find.byKey(ValueKey(key)));
            await _settle(t, f);
          }
          await t.tap(find.byKey(const ValueKey('rail-chat')));
          await _settle(t, f);
          expect(_path(t, f), '/s/alpha/channel/ca');
          expect(_railSelected(t), 'chat');
          await f.close(t);
        },
      );
    }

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

  // Web layout.sidebar.saved: the sidebar collection's own word, which
  // differs from the other "Saved" keys in es, pt-br, ru and ko.
  testWidgets('a guest\'s Saved reads as the sidebar collection', (t) async {
    const es = {'slock.displayLanguage': 'es'};
    var f = await _mount(
      t,
      role: 'guest',
      width: 1280,
      uri: '/s/alpha/channel/ca',
      preferences: es,
    );
    final rail = t.widget<RaftWorkspaceRail>(find.byType(RaftWorkspaceRail));
    expect(
      rail.destinations.singleWhere((d) => d.id == 'saved').label,
      'Guardados',
    );
    await f.close(t);
    f = await _mount(t, role: 'guest', width: 390, preferences: es);
    await openServerPopover(t, flush: f.flush);
    expect(
      find.descendant(
        of: find.byKey(serverPageKey('saved')),
        matching: find.text('Guardados'),
      ),
      findsOneWidget,
    );
    await f.close(t);
  });

  // Web MainLayout DefaultRoute: a Guest has no channel list, so with no
  // channel it can read its server's root says so, with the way to Settings
  // (NoConversation.tsx GuestNoChannel); a phone keeps the tab bar.
  for (final width in [1280.0, 390.0]) {
    testWidgets('a guest with no channel is told so at ${width.toInt()}px', (
      t,
    ) async {
      final f = await _mount(
        t,
        role: 'guest',
        width: width,
        setup: (f) => f.overrides['GET /channels'] = (_) => [],
      );
      expect(_path(t, f), '/s/alpha');
      expect(find.byKey(_noChannel), findsOneWidget);
      expect(
        find.text("You don't have access to any channel in Alpha"),
        findsOneWidget,
      );
      expect(find.byKey(_mobileHome), findsNothing);
      expect(find.byKey(_sidebarSaved), findsNothing);
      if (width < 768) expect(find.byKey(_bar), findsOneWidget);
      await t.tap(find.byKey(const Key('guest-no-channel-settings')));
      await _settle(t, f);
      expect(_path(t, f), startsWith('/s/alpha/settings'));
      await f.close(t);
    });
  }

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

    // Web shellRouteLayout.ts: a Guest's phone has no channel list page,
    // not even for the frame before its root goes on into its channel.
    testWidgets('a guest\'s phone never draws the channel list', (t) async {
      var listed = false;
      final f = await _mount(
        t,
        role: 'guest',
        width: 390,
        setup: (f) =>
            f.onFrame = () =>
                listed |= find.byKey(_mobileHome).evaluate().isNotEmpty,
      );
      expect(_path(t, f), '/s/alpha/channel/ca');
      expect(listed, isFalse);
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

    // Web guestShell.ts useGuestHome `overlayOpen`: the Tasks / Files card or
    // an Artifact over a Guest's Home is pushed, so it covers the tab bar.
    final covers =
        <
          String,
          (
            void Function(WorkspaceController),
            void Function(WorkspaceController),
            Key,
          )
        >{
          'Tasks card': (
            (w) => ChannelSideCards.toggle(w, ChannelSideCard.tasks),
            (w) => ChannelSideCards.close(w, ChannelSideCard.tasks),
            const Key('channel-side-overlay'),
          ),
          'Files card': (
            (w) => ChannelSideCards.toggle(w, ChannelSideCard.files),
            (w) => ChannelSideCards.close(w, ChannelSideCard.files),
            const Key('channel-side-overlay'),
          ),
          'Artifact': (
            (w) => ChannelArtifactPlace.of(w).show(
              'ca',
              const ArtifactLinkTarget('fixture'),
              returnFocus: () {},
            ),
            (w) => ChannelArtifactPlace.of(w).close('ca'),
            const Key('channel-side-overlay'),
          ),
        };
    for (final MapEntry(key: name, value: (open, close, layer))
        in covers.entries) {
      testWidgets('a guest\'s $name over its Home covers the tab bar', (
        t,
      ) async {
        final f = await _mount(t, role: 'guest', width: 390);
        expect(find.byKey(_bar), findsOneWidget);
        expect(find.byKey(_back), findsNothing);
        open(f.workspace(t));
        await _settle(t, f);
        expect(find.byKey(layer), findsOneWidget);
        expect(find.byKey(_bar), findsNothing);
        expect(find.byKey(_back), findsOneWidget);
        await t.tap(find.byKey(_back));
        await t.pump();
        expect(find.byKey(layer), findsNothing);
        expect(_path(t, f), '/s/alpha/channel/ca');
        expect(find.byKey(_bar), findsOneWidget);
        expect(find.byKey(_back), findsNothing);
        open(f.workspace(t));
        await t.pump();
        expect(find.byKey(layer), findsOneWidget);
        expect(find.byKey(_bar), findsNothing);
        close(f.workspace(t));
        await t.pump();
        expect(find.byKey(layer), findsNothing);
        expect(find.byKey(_bar), findsOneWidget);
        open(f.workspace(t));
        await t.pump();
        expect(find.byKey(layer), findsOneWidget);
        expect(find.byKey(_bar), findsNothing);
        expect(await t.binding.handlePopRoute(), isTrue);
        await _settle(t, f);
        expect(find.byKey(layer), findsNothing);
        expect(_path(t, f), '/s/alpha/channel/ca');
        expect(find.byKey(_bar), findsOneWidget);
        expect(find.byKey(_back), findsNothing);
        await f.close(t);
      });
    }

    testWidgets('a member keeps the Home list and a pushed channel', (t) async {
      final f = await _mount(t, role: 'member', width: 390);
      expect(_path(t, f), '/s/alpha');
      expect(find.byKey(_sidebarSaved), findsOneWidget);
      await openServerPopover(t, flush: f.flush);
      expect(find.byKey(serverPageKey('saved')), findsNothing);
      await f.close(t);
    });
  });

  // Web NoConversation.tsx + guestShell.ts `useGuestUnreadableRedirect`:
  // a Guest reads only the conversations in its lists, so an unreadable
  // channel, DM, or channel-scoped search redirects to its bound channel (or
  // server root / GuestNoChannel when it has none). Being removed while open
  // (`isLost`) stays on the lost page with Open Settings.
  group('unreadable redirect', () {
    for (final width in [1280.0, 390.0]) {
      for (final path in ['/s/alpha/channel/other', '/s/alpha/dm/d1']) {
        testWidgets(
          'a guest opening $path at ${width.toInt()}px redirects to its bound '
          'channel',
          (t) async {
            final f = await _mount(
              t,
              role: 'guest',
              width: width,
              uri: path,
              setup: (f) {
                f.overrides['GET /channels/other'] = (_) => {
                  'error': 'Access denied',
                };
                f.adapter.statuses['GET /channels/other'] = 403;
                f.overrides['GET /channels/d1'] = (_) => {
                  'error': 'Access denied',
                };
                f.adapter.statuses['GET /channels/d1'] = 403;
              },
            );
            expect(_path(t, f), '/s/alpha/channel/ca');
            expect(find.text('Select a channel'), findsNothing);
            expect(
              find.byKey(const ValueKey('conversation-unavailable')),
              findsNothing,
            );
            if (width < 768) expect(find.byKey(_bar), findsOneWidget);
            await f.close(t);
          },
        );
      }

      testWidgets('a guest with no channels opening an unreadable channel at '
          '${width.toInt()}px lands on GuestNoChannel', (t) async {
        final f = await _mount(
          t,
          role: 'guest',
          width: width,
          uri: '/s/alpha/channel/archived',
          setup: (f) {
            f.overrides['GET /channels'] = (_) => [];
            f.overrides['GET /channels/archived'] = (_) => {
              'error': 'Access denied',
            };
            f.adapter.statuses['GET /channels/archived'] = 403;
          },
        );
        expect(_path(t, f), '/s/alpha');
        expect(find.byKey(_noChannel), findsOneWidget);
        expect(find.text('Select a channel'), findsNothing);
        if (width < 768) expect(find.byKey(_bar), findsOneWidget);
        await f.close(t);
      });
    }

    testWidgets(
      'a guest on channel-scoped search redirects when unreadable and stays '
      'for its own channel',
      (t) async {
        var f = await _mount(
          t,
          role: 'guest',
          width: 1280,
          uri: '/s/alpha/search?channelId=other',
        );
        expect(_path(t, f), '/s/alpha/channel/ca');
        await f.close(t);

        f = await _mount(
          t,
          role: 'guest',
          width: 1280,
          uri: '/s/alpha/search?channelId=ca',
        );
        expect(
          f.router(t).currentConfiguration.toString(),
          '/s/alpha/search?channelId=ca',
        );
        await f.close(t);
      },
    );

    testWidgets(
      'a guest removed from its open channel stays on the access-lost page '
      'with Open Settings',
      (t) async {
        final f = await _mount(
          t,
          role: 'guest',
          width: 1280,
          uri: '/s/alpha/channel/ca',
        );
        final w = f.workspace(t);
        ChannelAccessLoss.of(w.client).noteReadError(
          'ca',
          RaftApiException.response(
            'Access denied',
            status: 403,
            body: const {'error': 'Access denied'},
          ),
        );
        w.channels = [];
        w.notifyListeners();
        await _settle(t, f);
        expect(_path(t, f), '/s/alpha/channel/ca');
        expect(
          find.byKey(const ValueKey('channel-access-lost')),
          findsOneWidget,
        );
        expect(find.text('Open Settings'), findsOneWidget);
        await f.close(t);
      },
    );

    // B1 (review #857): phone host must reconcile when guestUnreadableLocation
    // flips false -> true without changing guestHomeOf or navigation revision.
    testWidgets(
      'on a phone, revoking an archived-only channel during its search '
      'redirects to GuestNoChannel',
      (t) async {
        final f = await _mount(
          t,
          role: 'guest',
          width: 390,
          uri: '/s/alpha/search?channelId=c_arch',
          setup: (f) {
            f.overrides['GET /channels'] = (_) => [
              {
                'id': 'c_arch',
                'name': 'old-channel',
                'type': 'channel',
                'serverId': 'a',
                'joined': true,
                'archived': true,
                'latestSeq': '1',
              },
            ];
          },
        );
        expect(_path(t, f), '/s/alpha/search');
        final w = f.workspace(t);
        w.channel = null;
        w.notifyListeners();
        await _settle(t, f);
        w.channels = [];
        w.notifyListeners();
        await _settle(t, f);
        expect(_path(t, f), '/s/alpha');
        expect(find.byKey(_noChannel), findsOneWidget);
        expect(find.byKey(const Key('guest-root-pending')), findsNothing);
        await f.close(t);
      },
    );

    testWidgets(
      'on a phone, clearing messageLinkFailure on an unreadable channel '
      'redirects to the bound channel',
      (t) async {
        final f = await _mount(
          t,
          role: 'guest',
          width: 390,
          uri: '/s/alpha/channel/ca',
          setup: (f) {
            f.overrides['GET /channels/other'] = (_) => {
              'error': 'Access denied',
            };
            f.adapter.statuses['GET /channels/other'] = 403;
          },
        );
        final w = f.workspace(t);
        w.navigation.navigate(
          RaftLocation.at(
            serverSlug: 'alpha',
            route: RaftRoute.channel,
            entityId: 'other',
            query: const {'msg': 'm99'},
          ),
        );
        w.navigation.messageLinkFailure = MessageLinkLanding(
          authority: w.navigationAuthority,
          revision: w.navigationRevision,
          onBack: () {
            w.navigation.messageLinkFailure = null;
            w.notifyListeners();
          },
        );
        w.notifyListeners();
        await _settle(t, f);
        expect(
          find.byKey(const ValueKey('message-link-unavailable')),
          findsOneWidget,
        );
        w.navigation.messageLinkFailure!.onBack();
        await _settle(t, f);
        expect(_path(t, f), '/s/alpha/channel/ca');
        expect(
          find.byKey(const ValueKey('message-link-unavailable')),
          findsNothing,
        );
        await f.close(t);
      },
    );

    // B2 (review #857): desktop Search and Activity content slots
    // (`?open=channel:` and `?open=dm:`) route through ChannelById / DmById ->
    // NoConversation on Web (`MainLayout.tsx:899-901`), so Guests redirect.
    for (final uri in [
      '/s/alpha/search?open=channel:other',
      '/s/alpha/search?open=dm:d1',
      '/s/alpha/activity?open=channel:other',
      '/s/alpha/search?channelId=ca&open=channel:other',
    ]) {
      testWidgets(
        'desktop guest on unreadable content slot $uri redirects to its '
        'bound channel',
        (t) async {
          final f = await _mount(
            t,
            role: 'guest',
            width: 1280,
            uri: uri,
            setup: (f) {
              f.overrides['GET /channels/other'] = (_) => {
                'error': 'Access denied',
              };
              f.adapter.statuses['GET /channels/other'] = 403;
              f.overrides['GET /channels/d1'] = (_) => {
                'error': 'Access denied',
              };
              f.adapter.statuses['GET /channels/d1'] = 403;
            },
          );
          expect(_path(t, f), '/s/alpha/channel/ca');
          expect(
            find.byKey(const ValueKey('conversation-unavailable')),
            findsNothing,
          );
          await f.close(t);
        },
      );
    }

    testWidgets(
      'desktop guest on its own channel in a Search content slot stays put',
      (t) async {
        final f = await _mount(
          t,
          role: 'guest',
          width: 1280,
          uri: '/s/alpha/search?open=channel:ca',
        );
        expect(
          f.router(t).currentConfiguration.toString(),
          '/s/alpha/search?open=channel%3Aca',
        );
        await f.close(t);
      },
    );
  });
}
