// Chat object windows, the UI half (Web 1.45 chatWindowOpening.ts,
// ChatObjectWindows.tsx, SidebarRowContextMenu.tsx): opening from the
// sidebar, the window's shell, its navigation rule, the main window's
// navigation hook and the window title.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/raft_location.dart';
import 'package:raft_flutter/data/workspace_cache.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/data/workspace_entity_directory.dart'
    show WorkspaceEntityKind;
import 'package:raft_flutter/features/workspace_view.dart';
import 'package:raft_flutter/platform/app_services.dart';
import 'package:raft_flutter/platform/desktop_object_windows.dart';
import 'package:raft_flutter/platform/desktop_windows.dart';
import 'package:raft_flutter/platform/window_title.dart';
import 'package:raft_ui/raft_ui.dart';

import 'app_global_server_selector_test.dart' show RootFixture;
import 'desktop_server_windows_test.dart' show WindowsFixture;
import 'desktop_window_broker_test.dart' show Peer;
import 'message_presentation_test.dart' show MessageAdapter;
import 'workspace_source_location_contract_test.dart' show pageFixture;

/// The primary window's object windows: records each open request.
class HostFixture extends WindowsFixture implements DesktopObjectWindowHost {
  final requests = <ObjectWindowRequest>[];
  var result = ObjectWindowOpenResult.opened;
  @override
  Future<ObjectWindowOpenResult> openObject(ObjectWindowRequest request) async {
    requests.add(request);
    return result;
  }

  @override
  void Function() bindNavigation(
    Future<void> Function(Uri location)? onNavigate,
  ) => () {};
}

/// A chat window's engine: records what it sends to the main window.
class ChatWindowFixture extends WindowsFixture implements DesktopObjectWindow {
  ChatWindowFixture(String key, String location, {this.server = 's1'})
    : object = ObjectWindowRoute(
        kind: ObjectWindowKind.chat,
        key: key,
        location: Uri.parse(location),
      );
  final String server;
  @override
  final ObjectWindowRoute object;
  final main = <Uri>[], inMain = <Uri>[], selected = <String>[];
  bool resolved = false;
  @override
  bool get isChild => true;
  @override
  String get navigationNamespace => 'fixture-chat';
  @override
  String? get startupServerId => resolved ? null : server;
  @override
  Uri get initialLocation => object.location;
  @override
  void bind(
    RaftClient? client,
    String? serverId, {
    Future<void> Function()? onLogout,
    WorkspaceCache? cache,
    Future<bool> Function()? prepareClose,
    void Function()? cancelClose,
  }) {
    if (serverId != null) resolved = true;
  }

  @override
  Future<void> selectServer(String serverId) async => selected.add(serverId);
  @override
  Future<void> navigateMain(Uri location) async => main.add(location);
  @override
  Future<bool> openInMain(Uri location) async {
    inMain.add(location);
    return true;
  }

  /// Times this window closed itself.
  int closes = 0;
  @override
  Future<void> close() async => closes++;
}

typedef Page = (WorkspaceController, MessageAdapter);

/// A desktop WorkspaceView on channel c1 of "demo", with a second channel c2
/// and a DM d1 in its sidebar, in [windows]. [flag] answers
/// chat_object_window_v0; [seed] runs before the view mounts.
Future<Page> mountWorkspace(
  WidgetTester t,
  DesktopWindows windows, {
  bool flag = true,
  List<Map<String, dynamic>> agents = const [],
  Size size = const Size(1280, 800),
  FutureOr<void> Function(WorkspaceController w, MessageAdapter api)? seed,
  StreamController<RaftEvent>? live,
}) async {
  final (w, api) = await pageFixture(t, section: 'chat', live: live);
  final c2 = RaftChannel({'id': 'c2', 'name': 'second', 'joined': true});
  final d1 = RaftChannel({
    'id': 'd1',
    'name': 'dm',
    'type': 'dm',
    'peerType': 'user',
    'peerId': 'bob',
    'peerDisplayName': 'Bob',
  });
  w.channels = [w.channel!, c2];
  w.dms = [d1];
  api.routes['GET /agents'] = (_) => agents;
  api.routes['GET /servers/s1/members'] = (_) => [];
  api.routes['GET /servers/unread-summary'] = (_) => [];
  for (final id in ['c1', 'c2', 'd1']) {
    api.routes['GET /messages/channel/$id'] = (_) => {
      'messages': [
        {
          'id': 'm-$id',
          'channelId': id,
          'seq': '5',
          'senderId': 'bob',
          'content': 'hi',
          'createdAt': '2026-11-30T00:00:00Z',
        },
      ],
    };
    api.routes['POST /channels/$id/read'] = (_) => {};
  }
  api.routes['POST /feature-flags/evaluate'] = (_) => {
    'evaluations': [
      {'key': 'chat_object_window_v0', 'enabled': flag},
    ],
  };
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  if (seed != null) await t.runAsync(() async => seed(w, api));
  await t.pumpWidget(
    MaterialApp(
      theme: raftTheme().copyWith(platform: defaultTargetPlatform),
      home: AppServicesScope(
        services: AppServices.updatesDisabledForTestOrPreview(
          desktopWindows: windows,
        ),
        child: RaftToastHost(
          child: WorkspaceView(
            controller: w,
            appearance: RaftAppearance(),
            onAppearance: (_) async {},
            onLogout: () async {},
            onChooseServer: () {},
          ),
        ),
      ),
    ),
  );
  await settle(t);
  return (w, api);
}

Future<void> settle(WidgetTester t) async {
  await t.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 30)),
  );
  await t.pumpAndSettle();
}

Future<void> unmount(WidgetTester t) async {
  await t.pumpWidget(const SizedBox());
  await t.pumpAndSettle();
}

/// Clicks [row] with the mouse, [keys] held.
Future<void> clickWith(
  WidgetTester t,
  Finder row,
  List<LogicalKeyboardKey> keys,
) async {
  for (final key in keys) {
    await t.sendKeyDownEvent(key);
  }
  await t.tap(row, kind: PointerDeviceKind.mouse);
  for (final key in keys.reversed) {
    await t.sendKeyUpEvent(key);
  }
  await settle(t);
}

const ctrl = LogicalKeyboardKey.controlLeft,
    meta = LogicalKeyboardKey.metaLeft,
    alt = LogicalKeyboardKey.altLeft,
    shift = LogicalKeyboardKey.shiftLeft;

final c1Row = find.byKey(const ValueKey('sidebar-channel-c1'));
final c2Row = find.byKey(const ValueKey('sidebar-channel-c2'));

void main() {
  group('opening from the sidebar', () {
    testWidgets(
      'Cmd-click on Apple, Ctrl-click elsewhere opens the row in its window; a plain, Alt or Shift click opens it here',
      (t) async {
        final apple = defaultTargetPlatform == TargetPlatform.macOS;
        final primary = apple ? meta : ctrl, other = apple ? ctrl : meta;
        final host = HostFixture();
        final (w, _) = await mountWorkspace(t, host);
        for (final (keys, window) in [
          ([primary], true),
          (<LogicalKeyboardKey>[], false),
          ([other], false),
          ([primary, alt], false),
          ([primary, shift], false),
          ([primary, other], false),
        ]) {
          await clickWith(t, c1Row, const []);
          expect(w.channel!.id, 'c1');
          final before = host.requests.length;
          await clickWith(t, c2Row, keys);
          final reason = '$keys on $defaultTargetPlatform';
          if (window) {
            expect(host.requests, hasLength(before + 1), reason: reason);
            final request = host.requests.last;
            expect(request.kind, ObjectWindowKind.chat);
            expect(request.key, 'c2');
            expect(request.serverId, 's1');
            expect(request.location, Uri(path: '/s/demo/channel/c2'));
            expect(request.opener, isNotNull, reason: 'focus comes back here');
            expect(w.channel!.id, 'c1', reason: 'this window stays');
          } else {
            expect(host.requests, hasLength(before), reason: reason);
            expect(w.channel!.id, 'c2', reason: reason);
            expect(w.location.entityId, 'c2');
          }
        }
        // A DM row opens on the dm route.
        await clickWith(t, find.byKey(const ValueKey('sidebar-channel-d1')), [
          primary,
        ]);
        expect(host.requests.last.location, Uri(path: '/s/demo/dm/d1'));
        await unmount(t);
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.macOS,
        TargetPlatform.linux,
        TargetPlatform.windows,
      }),
    );

    for (final (name, flag, host) in [
      ('the flag off', false, true),
      ('no object windows here (a child window)', true, false),
    ]) {
      testWidgets(
        'with $name a Ctrl-click is a plain click and the menu has no Open in new window',
        (t) async {
          final windows = host ? HostFixture() : WindowsFixture();
          final (w, _) = await mountWorkspace(t, windows, flag: flag);
          await clickWith(t, c2Row, [ctrl]);
          expect(w.channel!.id, 'c2');
          if (windows is HostFixture) expect(windows.requests, isEmpty);
          await t.tap(c1Row, buttons: kSecondaryMouseButton);
          await t.pumpAndSettle();
          expect(find.text('Leave channel'), findsOneWidget, reason: 'menu');
          expect(find.text('Open in new window'), findsNothing);
          await unmount(t);
        },
        variant: TargetPlatformVariant.only(TargetPlatform.linux),
      );
    }

    testWidgets(
      'the row menu has Open in new window with the platform hint and opens the window',
      (t) async {
        final host = HostFixture();
        final (w, _) = await mountWorkspace(t, host);
        await t.tap(c2Row, buttons: kSecondaryMouseButton);
        await t.pumpAndSettle();
        final item = find.byKey(
          const ValueKey('sidebar-menu-open-in-new-window'),
        );
        expect(item, findsOneWidget);
        expect(
          find.descendant(of: item, matching: find.text('Open in new window')),
          findsOneWidget,
        );
        final hint = defaultTargetPlatform == TargetPlatform.macOS
            ? '⌘ Click'
            : 'Ctrl+Click';
        expect(
          find.descendant(of: item, matching: find.text(hint)),
          findsOneWidget,
        );
        await t.tap(item);
        await settle(t);
        expect(host.requests.single.key, 'c2');
        expect(w.channel!.id, 'c1');
        // A DM row's menu has it too.
        await t.tap(
          find.byKey(const ValueKey('sidebar-channel-d1')),
          buttons: kSecondaryMouseButton,
        );
        await t.pumpAndSettle();
        await t.tap(
          find.byKey(const ValueKey('sidebar-menu-open-in-new-window')),
        );
        await settle(t);
        expect(host.requests.last.location, Uri(path: '/s/demo/dm/d1'));
        await unmount(t);
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.macOS,
        TargetPlatform.linux,
      }),
    );

    testWidgets(
      "an agent row opens its DM in a window, making the DM when it has none",
      (t) async {
        final host = HostFixture();
        final (w, api) = await mountWorkspace(
          t,
          host,
          agents: [
            {'id': 'agent-1', 'name': 'Ada'},
            {'id': 'agent-2', 'name': 'Bea'},
          ],
        );
        // Agent rows are the pinned (or sectioned) ones.
        w.sidebarOrder = {
          'pinned': [
            {'kind': 'agent', 'id': 'agent-1'},
            {'kind': 'agent', 'id': 'agent-2'},
          ],
        };
        w.dms = [
          ...w.dms,
          RaftChannel({
            'id': 'ad1',
            'type': 'dm',
            'peerType': 'agent',
            'peerId': 'agent-1',
            'joined': true,
          }),
        ];
        await t.runAsync(
          () => w.entityDirectory.refresh(WorkspaceEntityKind.agents),
        );
        await settle(t);
        await clickWith(
          t,
          find.byKey(const ValueKey('sidebar-agent:agent-1')),
          [ctrl],
        );
        expect(host.requests.single.location, Uri(path: '/s/demo/dm/ad1'));
        expect(w.channel!.id, 'c1');
        final made = <Object?>[];
        api.routes['POST /channels/dm'] = (body) {
          made.add(body);
          return {
            'id': 'ad2',
            'type': 'dm',
            'peerType': 'agent',
            'peerId': 'agent-2',
            'joined': true,
          };
        };
        await clickWith(
          t,
          find.byKey(const ValueKey('sidebar-agent:agent-2')),
          [ctrl],
        );
        expect(made, hasLength(1));
        expect(host.requests.last.location, Uri(path: '/s/demo/dm/ad2'));
        expect(w.channel!.id, 'c1');
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets('past the limit a toast says so and nothing opens here', (
      t,
    ) async {
      final host = HostFixture()..result = ObjectWindowOpenResult.limit;
      final (w, _) = await mountWorkspace(t, host);
      await clickWith(t, c2Row, [ctrl]);
      expect(host.requests, hasLength(1));
      expect(
        find.text('You can open up to $maxObjectWindows windows at once'),
        findsOneWidget,
      );
      expect(w.channel!.id, 'c1');
      await unmount(t);
    }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

    testWidgets('a window that cannot open leaves the click to open here', (
      t,
    ) async {
      final host = HostFixture()..result = ObjectWindowOpenResult.failed;
      final (w, _) = await mountWorkspace(t, host);
      await clickWith(t, c2Row, [ctrl]);
      expect(host.requests, hasLength(1));
      expect(w.channel!.id, 'c2');
      await unmount(t);
    }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
  });

  group('the chat window', () {
    testWidgets(
      'shows the conversation header with Open in main window, the chat and composer, and no sidebar, rail or top bar',
      (t) async {
        final window = ChatWindowFixture('c1', '/s/demo/channel/c1');
        await mountWorkspace(t, window);
        expect(
          find.byKey(const Key('workspace-channel-header')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('chat-window-open-in-main')),
          findsOneWidget,
        );
        expect(find.byType(RaftComposer), findsOneWidget);
        expect(find.byKey(const Key('workspace-sidebar-panel')), findsNothing);
        expect(find.byKey(const ValueKey('sidebar-channel-c2')), findsNothing);
        expect(find.byKey(const Key('topbar-workspace')), findsNothing);
        expect(find.byType(RaftWorkspaceRail), findsNothing);
        expect(
          t
              .widget<RaftAdaptiveWorkspace>(find.byType(RaftAdaptiveWorkspace))
              .railVisible,
          isFalse,
        );
        await unmount(t);

        // The same page in the main window keeps its chrome.
        await mountWorkspace(t, HostFixture());
        expect(
          find.byKey(const Key('workspace-sidebar-panel')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('chat-window-open-in-main')), findsNothing);
        expect(find.byType(RaftWorkspaceRail), findsOneWidget);
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets(
      'Open in main window sends the conversation, with the thread open here',
      (t) async {
        final window = ChatWindowFixture('c1', '/s/demo/channel/c1');
        final (w, _) = await mountWorkspace(t, window);
        await t.tap(find.byKey(const Key('chat-window-open-in-main')));
        await settle(t);
        expect(window.inMain, [Uri(path: '/s/demo/channel/c1')]);
        // A thread stays in this window ...
        w.navigation.navigate(w.location.withQuery({'thread': 'c1:m1'}));
        expect(window.main, isEmpty);
        expect(w.location.thread.toString(), 'c1:m1');
        // ... and goes along to the main window.
        await t.tap(find.byKey(const Key('chat-window-open-in-main')));
        await settle(t);
        expect(
          window.inMain.last,
          Uri(path: '/s/demo/channel/c1', queryParameters: {'thread': 'c1:m1'}),
        );
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets(
      'another conversation, a profile, search or a page goes to the main window; this window stays',
      (t) async {
        final window = ChatWindowFixture('c1', '/s/demo/channel/c1');
        final (w, _) = await mountWorkspace(t, window);
        final here = w.location.uri;
        // Its own thread, tasks and files stay.
        w.navigation.navigate(w.location.withQuery({'chatTab': 'tasks'}));
        w.navigation.navigate(w.location.withQuery({'chatTab': null}));
        expect(window.main, isEmpty);

        w.openProfile(RaftProfileKind.human, 'bob');
        await settle(t);
        expect(window.main.single.path, '/s/demo/channel/c1');
        expect(RaftLocation.fromUri(window.main.single).profile?.id, 'bob');
        expect(w.location.profile, isNull);

        await w.selectChannel(w.channels.last);
        await settle(t);
        expect(window.main.last, Uri(path: '/s/demo/channel/c2'));
        expect(w.channel!.id, 'c1');

        await t.runAsync(() => w.jumpToMessage('d1', 'm9'));
        await settle(t);
        expect(window.main.last, Uri.parse('/s/demo/dm/d1?msg=m9'));
        expect(w.channel!.id, 'c1');

        w.setSection('search');
        await settle(t);
        expect(window.main.last.path, '/s/demo/search');
        expect(w.location.uri, here);
        expect(window.main, hasLength(4));
        expect(
          find.byKey(const Key('workspace-channel-header')),
          findsOneWidget,
        );
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets('is titled "<conversation> · <server>"', (t) async {
      final window = ChatWindowFixture('c1', '/s/demo/channel/c1');
      final (w, _) = await mountWorkspace(t, window);
      expect(workspaceWindowTitle(w, object: window.object), '#test · Alpha');
      expect(workspaceWindowTitle(w), '#test | Alpha | Rafft');
      expect(chatWindowTitle('@Bob', ' '), '@Bob');
      await unmount(t);
    }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
  });

  group('servers', () {
    test('a chat window shows another server in the main window instead of switching', () async {
      final window = ChatWindowFixture('cb', '/s/beta/channel/cb', server: 'b');
      final beta = RaftRecord({'id': 'b', 'slug': 'beta'});
      final alpha = RaftRecord({'id': 'a', 'slug': 'alpha'});
      // Its startup selects its own server, and so does its server under a
      // slug renamed since it opened.
      await selectDesktopServer(window, beta, null, null);
      window.resolved = true;
      await selectDesktopServer(
        window,
        RaftRecord({'id': 'b', 'slug': 'new-beta'}),
        null,
        RaftRecord({'id': 'b', 'slug': 'beta'}),
      );
      expect(window.selected, ['b', 'b']);
      expect(window.main, isEmpty);
      await expectLater(
        selectDesktopServer(
          window,
          alpha,
          Uri.parse('/s/alpha/channel/ca'),
          beta,
        ),
        throwsA(isA<ObjectWindowShownInMain>()),
      );
      await expectLater(
        selectDesktopServer(
          window,
          alpha,
          Uri.parse('/s/beta/channel/cb'),
          beta,
        ),
        throwsA(isA<ObjectWindowShownInMain>()),
      );
      expect(window.main, [
        Uri.parse('/s/alpha/channel/ca'),
        Uri(path: '/s/alpha'),
      ]);
      expect(window.selected, ['b', 'b']);
      // Other windows switch as before.
      final server = WindowsFixture();
      await selectDesktopServer(server, alpha, null, beta);
    });

    testWidgets(
      'the real app root opens a chat window at its conversation without sidebar or rail',
      (t) async {
        final f = RootFixture();
        final window = ChatWindowFixture(
          'cb',
          '/s/beta/channel/cb',
          server: 'b',
        );
        await f.mount(
          t,
          'light',
          1280,
          uri: window.initialLocation,
          desktopWindows: window,
        );
        final w = f.workspace(t);
        expect(w.server!.id, 'b');
        expect(w.location.uri.path, '/s/beta/channel/cb');
        expect(
          find.byKey(const Key('workspace-channel-header')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('chat-window-open-in-main')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('workspace-sidebar-panel')), findsNothing);
        expect(find.byType(RaftWorkspaceRail), findsNothing);
        expect(
          workspaceWindowTitle(w, object: window.object),
          '#general-b · Beta',
        );
        await f.close(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets(
      'the main window shows what a chat window sends it (AppServicesHost.onNavigate)',
      (t) async {
        final f = RootFixture();
        final peers = <Peer>[];
        late DesktopSessionBroker broker;
        broker = DesktopSessionBroker(
          createWindow: (binding, server, _) async {
            final peer = Peer(broker, binding);
            peers.add(peer);
            return peer;
          },
          focusPrimary: () async {},
        );
        await f.mount(
          t,
          'light',
          1280,
          uri: Uri(path: '/s/alpha/channel/ca'),
          desktopWindows: broker,
        );
        expect(f.workspace(t).server!.id, 'a');
        final opened = await t.runAsync(
          () => broker.openObject(
            ObjectWindowRequest(
              serverId: 'a',
              slug: 'alpha',
              kind: ObjectWindowKind.chat,
              key: 'ca',
              location: Uri(path: '/s/alpha/channel/ca'),
            ),
          ),
        );
        expect(opened, ObjectWindowOpenResult.opened);
        // Switching servers needs frames, so the main window is pumped while
        // the broker waits for it.
        final sent = broker.navigateMain(
          peers.single.id,
          Uri(path: '/s/beta/channel/cb'),
        );
        await f.flush(t);
        await t.runAsync(() => sent);
        await f.flush(t);
        final w = f.workspace(t);
        expect(w.server!.id, 'b');
        expect(w.location.uri.path, '/s/beta/channel/cb');
        await f.close(t);
        await t.runAsync(() async {
          await broker.dispose();
          for (final peer in peers) {
            await peer.stream.close();
          }
        });
      },
    );
  });
}
