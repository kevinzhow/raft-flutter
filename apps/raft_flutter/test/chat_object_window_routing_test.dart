// Chat object windows: what stays in the window and what goes to the main
// window (review #832 B1-B6, M1, M2, M4, M5). Web 1.45
// ChatObjectWindows.tsx (search, profile, openInMain, replaceChatWindow),
// ChatWindowRightColumn.tsx (no Artifact, no beside memory),
// MessageItem.tsx openThreadFromLink (only this conversation's threads),
// useOpenTask.ts (tasks in the main window), openArtifactInPlace.ts,
// ChatPanel.tsx (no mobile Back in a window), WebLinkRouter.tsx (mounted by
// the main layout only).

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/beside_memory.dart';
import 'package:raft_flutter/data/device_preferences.dart';
import 'package:raft_flutter/data/raft_location.dart';
import 'package:raft_flutter/data/raft_permalink.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/agent_lounge.dart';
import 'package:raft_flutter/features/artifacts/artifact_models.dart';
import 'package:raft_flutter/features/artifacts/artifact_place.dart';
import 'package:raft_flutter/features/beside_memory_sync.dart';
import 'package:raft_flutter/features/channel_artifact_place.dart';
import 'package:raft_flutter/features/channel_side_flags.dart';
import 'package:raft_flutter/features/channel_side_store.dart';
import 'package:raft_flutter/features/channel_side_web_preview.dart';
import 'package:raft_flutter/features/conversation_panel.dart';
import 'package:raft_flutter/features/mobile_workspace_pages.dart'
    show mobilePageStack;
import 'package:raft_flutter/features/quoted_message_preview.dart';
import 'package:raft_flutter/features/web_link_open.dart';
import 'package:raft_flutter/platform/desktop_object_windows.dart';
import 'package:raft_flutter/platform/desktop_windows.dart';
import 'package:raft_flutter/platform/window_title.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_global_server_selector_test.dart' show RootFixture;
import 'chat_object_window_test.dart'
    show
        ChatWindowFixture,
        HostFixture,
        clickWith,
        ctrl,
        mountWorkspace,
        settle,
        unmount;
import 'desktop_window_broker_test.dart' show Peer;
import 'message_presentation_test.dart' show MessageAdapter;

/// [actual] is [expected]'s path and query, however the query is encoded.
void expectPlace(Uri actual, String expected, {String? reason}) {
  final want = Uri.parse(expected);
  expect(actual.path, want.path, reason: reason);
  expect(actual.queryParameters, want.queryParameters, reason: reason);
}

const _artifact = 'pt_launch-plan';

BesideMemoryStore _memory(WorkspaceController w) => BesideMemoryStore(
  origin: w.client.origin,
  userId: w.client.user!.id,
  serverId: w.server!.id,
);

/// A chat window on c1; [size] wide unless said otherwise.
Future<(WorkspaceController, ChatWindowFixture)> _window(
  WidgetTester t, {
  Size size = const Size(1280, 800),
  List<Map<String, dynamic>> agents = const [],
  String key = 'c1',
  String route = 'channel',
  FutureOr<void> Function(WorkspaceController w, MessageAdapter api)? seed,
}) async {
  final window = ChatWindowFixture(key, '/s/demo/$route/$key');
  final (w, _) = await mountWorkspace(
    t,
    window,
    size: size,
    agents: agents,
    seed: seed,
  );
  return (w, window);
}

void main() {
  testWidgets(
    'B1: a chat window neither restores nor writes what was beside its conversation',
    (t) async {
      late BesideState remembered;
      final (w, window) = await _window(
        t,
        seed: (w, _) async {
          DevicePreferences.adopt(await SharedPreferences.getInstance());
          remembered = const BesideState(
            artifact: (id: _artifact, version: 2),
            profile: 'human:bob',
            front: BesideKind.profile,
          );
          _memory(w).remember('c1', remembered);
          BesideMemorySync.of(w).check = (w, state, _) async => {
            for (final kind in state.kinds) kind: BesideVisibility.visible,
          };
        },
      );
      addTearDown(DevicePreferences.reset);
      await settle(t);
      expect(window.main, isEmpty, reason: 'the main window stays put');
      expect(w.location.profile, isNull);
      expect(ChannelArtifactPlace.of(w).forConversation('c1'), isNull);
      // Opening and closing something beside it here writes nothing.
      ChannelArtifactPlace.of(
        w,
      ).show('c1', const ArtifactLinkTarget(_artifact, 5), returnFocus: () {});
      await settle(t);
      ChannelArtifactPlace.of(w).close('c1');
      await settle(t);
      expect(_memory(w).recall('c1'), remembered);
      await unmount(t);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  for (final size in [const Size(1280, 800), const Size(600, 800)]) {
    testWidgets(
      'B2: search in a ${size.width.toInt()}px chat window goes to the main window whole; this window stays',
      (t) async {
        final (w, window) = await _window(t, size: size);
        final here = w.location.uri;
        final search = find.byKey(const ValueKey('channel-topbar-search'));
        expect(search, findsOneWidget);
        await t.tap(search);
        await settle(t);
        expect(window.main, hasLength(1));
        expectPlace(window.main.single, '/s/demo/search?channelId=c1&defer=1');
        expect(w.location.uri, here);
        expect(find.byKey(const Key('quick-switcher-dialog')), findsNothing);
        expect(find.byType(Dialog), findsNothing);

        await clickWith(t, find.byType(ConversationPanel).first, const []);
        await t.sendKeyDownEvent(ctrl);
        await t.sendKeyEvent(LogicalKeyboardKey.keyK);
        await t.sendKeyUpEvent(ctrl);
        await settle(t);
        expect(window.main, hasLength(2));
        expectPlace(window.main.last, '/s/demo/search');
        expect(w.location.uri, here);
        expect(find.byType(Dialog), findsNothing);
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );
  }

  testWidgets(
    "B3: another conversation's thread goes to the main window whole; this one's stays",
    (t) async {
      final (w, window) = await _window(t);
      final here = w.location.uri;
      await t.runAsync(
        () => openRaftPermalink(
          w,
          const RaftPermalink(
            routeKind: 'channel',
            serverSlug: 'demo',
            channelId: 'c2',
            messageId: 'r1',
            threadParentMessageId: 'm9',
          ),
        ),
      );
      await settle(t);
      expect(window.main, hasLength(1));
      expectPlace(window.main.single, '/s/demo/channel/c2?thread=c2:m9&msg=r1');
      expect(w.location.uri, here);
      expect(w.threadIdentity, isNull);
      // A thread opened by its identity alone goes the same way.
      await t.runAsync(
        () =>
            w.openThreadIdentity(parentChannelId: 'c2', parentMessageId: 'm8'),
      );
      await settle(t);
      expectPlace(window.main.last, '/s/demo/channel/c2?thread=c2:m8');
      expect(w.threadIdentity, isNull);

      // This conversation's own thread stays here.
      await t.runAsync(
        () =>
            w.openThreadIdentity(parentChannelId: 'c1', parentMessageId: 'm1'),
      );
      await settle(t);
      expect(window.main, hasLength(2));
      expect(w.location.thread.toString(), 'c1:m1');
      await unmount(t);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  testWidgets(
    'B3: a task, of this conversation or another, goes to the main window on its conversation',
    (t) async {
      final (w, window) = await _window(t);
      final here = w.location.uri;
      final panel = t.widget<ConversationPanel>(
        find.byType(ConversationPanel).first,
      );
      for (final channel in ['c2', 'c1']) {
        panel.onTask!({'id': 't9', 'channelId': channel}, () async {});
        await settle(t);
        expect(window.main, isNotEmpty);
        expect(
          RaftLocation.fromUri(window.main.last).task.toString(),
          '$channel:task:t9',
        );
        expect(window.main.last.path, '/s/demo/channel/$channel');
        expect(w.location.uri, here);
        expect(w.location.task, isNull);
      }
      await unmount(t);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  testWidgets(
    'B3: an Artifact opens beside the conversation in the main window, not here',
    (t) async {
      final (w, window) = await _window(t);
      final here = w.location.uri;
      await openWorkspaceArtifact(
        t.element(find.byType(ConversationPanel).first),
        w,
        const ArtifactLinkTarget(_artifact, 3),
      );
      await settle(t);
      expect(ChannelArtifactPlace.of(w).forConversation('c1'), isNull);
      expect(window.main, isNotEmpty);
      expectPlace(
        window.main.last,
        '/s/demo/channel/c1?artifact=$_artifact&version=3',
      );
      expect(w.location.uri, here);
      await unmount(t);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  testWidgets(
    'B5: a narrow chat window has no mobile Back; the main window keeps it',
    (t) async {
      final (w, _) = await _window(t, size: const Size(600, 800));
      expect(find.byKey(const Key('mobile-detail-back')), findsNothing);
      // Nor a page of the main window under it for a gesture to reach.
      expect(mobilePageStack(w.navigation), [w.location]);
      await unmount(t);
      await mountWorkspace(t, HostFixture(), size: const Size(600, 800));
      expect(find.byKey(const Key('mobile-detail-back')), findsOneWidget);
      await unmount(t);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  for (final sub in ['thread=c1:m1', 'channelPage=settings:c1']) {
    testWidgets(
      'R2-B1: in a narrow chat window, Escape from ?$sub returns to the conversation, not the main window',
      (t) async {
        final (w, window) = await _window(t, size: const Size(600, 800));
        w.navigation.navigate(
          RaftLocation.fromUri(Uri.parse('/s/demo/channel/c1?$sub')),
        );
        await settle(t);
        expectPlace(w.location.uri, '/s/demo/channel/c1?$sub');
        await t.sendKeyEvent(LogicalKeyboardKey.escape);
        await settle(t);
        expectPlace(w.location.uri, '/s/demo/channel/c1');
        expect(window.main, isEmpty, reason: 'the main window stays put');
        // At the conversation itself there is nothing further back here.
        await t.sendKeyEvent(LogicalKeyboardKey.escape);
        await settle(t);
        expectPlace(w.location.uri, '/s/demo/channel/c1');
        expect(window.main, isEmpty);
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );
  }

  testWidgets(
    "B6: a Lounge's chat window is titled \"<Agent>'s Lounge · <server>\"",
    (t) async {
      final (w, window) = await _window(
        t,
        key: 'lg-1',
        agents: [
          {'id': 'agent-1', 'name': 'ada', 'displayName': 'Ada'},
        ],
        seed: (w, _) {
          w.channels = [
            ...w.channels,
            RaftChannel({
              'id': 'lg-1',
              'name': 'ada-lounge',
              'joined': true,
              'loungeAgentId': 'agent-1',
            }),
          ];
        },
      );
      await t.runAsync(() => w.entityDirectory.preload());
      expect(
        workspaceWindowTitle(w, object: window.object),
        "Ada's Lounge · Alpha",
      );
      await unmount(t);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  testWidgets(
    "M4: an agent DM window's Lounge goes to the main window and leaves this window's thread open",
    (t) async {
      final (w, window) = await _window(
        t,
        key: 'ad1',
        route: 'dm',
        agents: [
          {'id': 'agent-1', 'name': 'ada', 'displayName': 'Ada'},
        ],
        seed: (w, api) {
          w.dms = [
            ...w.dms,
            RaftChannel({
              'id': 'ad1',
              'name': 'ada',
              'type': 'dm',
              'peerType': 'agent',
              'peerId': 'agent-1',
              'joined': true,
            }),
          ];
          api.routes['GET /messages/channel/ad1'] = (_) => {'messages': []};
          api.routes['POST /agents/agent-1/lounge'] = (_) => {
            'channel': {
              'id': 'lg-1',
              'name': 'ada-lounge',
              'loungeAgentId': 'agent-1',
            },
            'joined': true,
          };
        },
      );
      await t.runAsync(() => w.selectChannel(w.dms.last));
      await settle(t);
      await t.runAsync(
        () =>
            w.openThreadIdentity(parentChannelId: 'ad1', parentMessageId: 'm1'),
      );
      await settle(t);
      expect(w.location.thread.toString(), 'ad1:m1');
      final opened = await t.runAsync(
        () => openAgentLounge(
          t.element(find.byType(ConversationPanel).first),
          w,
          'agent-1',
        ),
      );
      await settle(t);
      expect(opened, isTrue);
      expectPlace(window.main.last, '/s/demo/channel/lg-1');
      expect(w.location.thread.toString(), 'ad1:m1', reason: 'thread stays');
      expect(w.channel!.id, 'ad1');
      await unmount(t);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  testWidgets(
    'M1: the menu\'s Open in new window, when the window cannot open, opens it here',
    (t) async {
      final host = HostFixture()..result = ObjectWindowOpenResult.failed;
      final (w, _) = await mountWorkspace(t, host);
      await t.tap(find.byKey(const ValueKey('sidebar-channel-c2')), buttons: 2);
      await t.pumpAndSettle();
      await t.tap(
        find.byKey(const ValueKey('sidebar-menu-open-in-new-window')),
      );
      await settle(t);
      expect(host.requests.single.key, 'c2');
      expect(w.channel!.id, 'c2');
      await unmount(t);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  testWidgets(
    "M5: a chat window opens a message's web link in the system browser, never beside",
    (t) async {
      final voiceOver = ValueNotifier(false);
      addTearDown(voiceOver.dispose);
      addTearDown(DevicePreferences.reset);
      final (w, _) = await _window(
        t,
        seed: (w, _) async {
          DevicePreferences.adopt(await SharedPreferences.getInstance());
          FeatureFlagMemory.write(
            [
              w.client.origin,
              w.client.user?.id,
              w.server?.id,
              w.server?.string('role'),
            ],
            {ChannelSideFlags.webPreviewKey: true},
          );
          WebPreviewStore.of(w).platform = WebPreviewPlatform(
            operatingSystem: 'macos',
            voiceOver: voiceOver,
            webViewAvailable: true,
          );
        },
      );
      WebLinkOpenPreferences.instance.write(WebLinkOpenPreference.beside);
      addTearDown(() => WebLinkOpenPreferences.instance.write(null));
      expect(webPreviewAvailable(w), isTrue, reason: 'the main window would');
      expect(webPreviewConversationHost(w, 'c1'), isNull);
      final handled = await openWebLinkByPreference(
        t.element(find.byType(ConversationPanel).first),
        w,
        'https://example.com/page',
        conversationId: 'c1',
        openExternal: (_) {},
      );
      expect(handled, isFalse, reason: 'the caller opens the browser');
      expect(WebPreviewStore.of(w).page, isNull);
      await unmount(t);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  testWidgets(
    "M3: a chat window's Tasks and Files start closed and never touch the main window's",
    (t) async {
      addTearDown(DevicePreferences.reset);
      const open = 'raft.channelSide.openByConversation';
      final remembered = jsonEncode({
        'c1': {'tasks': true},
      });
      final (w, _) = await _window(
        t,
        seed: (w, _) async {
          SharedPreferences.setMockInitialValues({open: remembered});
          DevicePreferences.adopt(await SharedPreferences.getInstance());
        },
      );
      final store = ChannelSideStore.of(w);
      expect(
        store.cardOpen(ChannelSideCard.tasks, conversationId: 'c1'),
        isFalse,
      );
      store.setCollapsed(ChannelSideCard.files, true);
      await settle(t);
      expect(store.collapsed(ChannelSideCard.files), isTrue);
      expect(DevicePreferences.current!.getString(open), remembered);
      expect(
        DevicePreferences.current!.getString('raft.channelSide.collapsed'),
        isNull,
      );
      await unmount(t);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  testWidgets(
    "M2: Open in main window, before its conversation is shown, names its server's slug now",
    (t) async {
      final window = ChatWindowFixture('c9', '/s/old-slug/channel/c9');
      await mountWorkspace(t, window);
      await t.tap(find.byKey(const Key('chat-window-open-in-main')));
      await settle(t);
      expect(window.inMain, [Uri(path: '/s/demo/channel/c9')]);
      await unmount(t);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  group('the main window', () {
    Future<(RootFixture, DesktopSessionBroker, List<Peer>)> mountMain(
      WidgetTester t,
      String at,
    ) async {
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
        uri: Uri.parse(at),
        desktopWindows: broker,
      );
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
      return (f, broker, peers);
    }

    Future<void> send(
      WidgetTester t,
      RootFixture f,
      DesktopSessionBroker broker,
      String peer,
      String location,
    ) async {
      final sent = broker.navigateMain(peer, Uri.parse(location));
      await f.flush(t);
      await t.runAsync(() => sent);
      await f.flush(t);
    }

    Future<void> close(
      WidgetTester t,
      RootFixture f,
      DesktopSessionBroker broker,
      List<Peer> peers,
    ) async {
      await f.close(t);
      await t.runAsync(() async {
        await broker.dispose();
        for (final peer in peers) {
          await peer.stream.close();
        }
      });
    }

    testWidgets(
      "B4: shows another server's thread a chat window sends it, the thread kept",
      (t) async {
        final (f, broker, peers) = await mountMain(t, '/s/beta/channel/cb');
        expect(f.workspace(t).server!.id, 'b');
        await send(
          t,
          f,
          broker,
          peers.single.id,
          '/s/alpha/channel/ca?thread=ca:ma',
        );
        final w = f.workspace(t);
        expect(w.server!.id, 'a');
        expectPlace(w.location.uri, '/s/alpha/channel/ca?thread=ca:ma');
        await close(t, f, broker, peers);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets(
      'B3: shows an Artifact a chat window sends it beside that conversation',
      (t) async {
        final (f, broker, peers) = await mountMain(t, '/s/alpha/channel/ca');
        await send(
          t,
          f,
          broker,
          peers.single.id,
          '/s/alpha/channel/ca?artifact=$_artifact&version=3',
        );
        final w = f.workspace(t);
        expect(w.location.uri.path, '/s/alpha/channel/ca');
        expect(w.location.query('artifact'), isNull);
        expect(
          ChannelArtifactPlace.of(w).forConversation('ca')?.target,
          const ArtifactLinkTarget(_artifact, 3),
        );
        await close(t, f, broker, peers);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets(
      'M2: refuses a server it does not have; the chat window stays open',
      (t) async {
        final (f, broker, peers) = await mountMain(t, '/s/alpha/channel/ca');
        Object? error;
        final sent = broker
            .navigateMain(
              peers.single.id,
              Uri.parse('/s/stale-slug/channel/ca'),
              close: true,
            )
            .catchError((Object e) => error = e);
        await f.flush(t);
        await t.runAsync(() => sent);
        await f.flush(t);
        expect(error, isNotNull);
        final w = f.workspace(t);
        expect(w.server!.id, 'a');
        expect(w.location.uri.path, '/s/alpha/channel/ca');
        expect(peers.single.closes, 0);
        await close(t, f, broker, peers);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );
  });
}
