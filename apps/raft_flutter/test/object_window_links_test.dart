// Links in an object window (W45-09-12, Web 1.45 objectWindowLinkRouting.ts,
// ObjectWindowNavigation.tsx, useOpenRaftPermalink.ts, MessageItem.tsx
// openThreadFromLink): a link to a place of this app is shown where the
// window's rule says, here when the window shows it, else in the main
// window, which comes forward, with the whole location; an outside link
// opens as it does anywhere else (the system browser).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/announcement_cta.dart';
import 'package:raft_flutter/features/message_link_unavailable.dart';
import 'package:raft_flutter/features/message_presentation.dart';
import 'package:raft_flutter/features/web_link_open.dart';
import 'package:raft_flutter/features/workspace_view.dart';
import 'package:raft_flutter/platform/content_coordinator.dart';
import 'package:raft_flutter/platform/desktop_object_windows.dart';
import 'package:raft_flutter/platform/desktop_windows.dart';
import 'package:raft_flutter/platform/macos_dock_unread.dart';
import 'package:raft_flutter/platform/native_notifications.dart';

import 'app_global_server_selector_test.dart' show RootFixture;
import 'chat_object_window_routing_test.dart' show expectPlace;
import 'chat_object_window_test.dart'
    show ChatWindowFixture, mountWorkspace, settle, unmount;
import 'desktop_window_broker_test.dart' show Peer;
import 'message_presentation_test.dart' show MessageAdapter;
import 'thread_object_window_test.dart'
    show ThreadWindowFixture, mountThreadPage, openSideThread, threadAt;

const _app = 'https://app.raft.build';
const _msg = 'a1b2c3d4';

/// Opens [href] as a link in a message of [channel] in [w] (Web MessageItem
/// markdown anchors, card buttons with [plain]); what leaves the app goes to
/// the returned list.
Future<List<String>> _open(
  WidgetTester t,
  WorkspaceController w,
  String href, {
  String channel = 'c1',
  bool plain = false,
}) async {
  final external = <String>[];
  final message = MessagePresentation(
    controller: w,
    message: RaftMessage({
      'id': 'm-$channel',
      'channelId': channel,
      'senderId': 'bob',
      'content': href,
    }),
    onExternalLink: external.add,
  );
  await t.runAsync(
    () =>
        message.open(t.element(find.byType(WorkspaceView)), href, plain: plain),
  );
  await settle(t);
  return external;
}

void main() {
  group('a chat window', () {
    Future<(WorkspaceController, ChatWindowFixture, MessageAdapter)> chatWindow(
      WidgetTester t,
    ) async {
      final window = ChatWindowFixture('c1', '/s/demo/channel/c1');
      final (w, api) = await mountWorkspace(t, window);
      return (w, window, api);
    }

    testWidgets('shows a message link of its own conversation; it stays here', (
      t,
    ) async {
      final (w, window, _) = await chatWindow(t);
      final external = await _open(t, w, '$_app/s/demo/channel/c1?msg=$_msg');
      expect(window.main, isEmpty);
      expect(external, isEmpty);
      expect(w.location.entityId, 'c1');
      expect(
        w.navigation.entries.map((e) => e.query('msg')),
        contains(_msg),
        reason: 'it went to the message here',
      );
      await unmount(t);
    }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

    testWidgets(
      "sends another conversation's message link, and a card button's, to the main window whole",
      (t) async {
        final (w, window, _) = await chatWindow(t);
        final here = w.location.uri;
        await _open(t, w, '$_app/s/demo/channel/c2?msg=$_msg');
        expectPlace(window.main.single, '/s/demo/channel/c2?msg=$_msg');
        await _open(t, w, '$_app/s/demo/dm/d1?msg=$_msg', plain: true);
        expectPlace(window.main.last, '/s/demo/dm/d1?msg=$_msg');
        expect(w.location.uri, here);
        expect(w.channel!.id, 'c1');
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets(
      'sends a link to a conversation it has not loaded to the main window before asking for it here',
      (t) async {
        final (w, window, api) = await chatWindow(t);
        final here = w.location.uri;
        await _open(t, w, '$_app/s/demo/channel/c9?msg=$_msg');
        expect(window.main, hasLength(1));
        expectPlace(window.main.single, '/s/demo/channel/c9?msg=$_msg');
        expect(w.location.uri, here);
        expect(w.missingConversationChannelId, isNull);
        expect(api.calls.where((c) => c.path == '/channels/c9'), isEmpty);
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets(
      'sends a message link to a DM it has not loaded to the main window as a DM (review #836 M3)',
      (t) async {
        final (w, window, api) = await chatWindow(t);
        await _open(t, w, '$_app/s/demo/dm/d9?msg=$_msg');
        expectPlace(window.main.single, '/s/demo/dm/d9?msg=$_msg');
        expect(api.calls.where((c) => c.path == '/channels/d9'), isEmpty);
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets(
      "keeps its own conversation's thread link and sends another's to the main window",
      (t) async {
        final (w, window, _) = await chatWindow(t);
        await _open(t, w, '$_app/s/demo/channel/c2?thread=c2:aaaa1111');
        expectPlace(
          window.main.single,
          '/s/demo/channel/c2?thread=c2:aaaa1111&msg=aaaa1111',
        );
        expect(w.threadIdentity, isNull);
        await _open(t, w, '$_app/s/demo/channel/c1?thread=c1:bbbb2222');
        expect(window.main, hasLength(1));
        expect(w.location.thread.toString(), 'c1:bbbb2222');
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets(
      "sends in-app references (a channel, a message, a person) to the main window; this window's own stays",
      (t) async {
        final (w, window, _) = await chatWindow(t);
        final here = w.location.uri;
        await _open(t, w, 'raft-ref://channel/c2');
        expectPlace(window.main.last, '/s/demo/channel/c2');
        await _open(t, w, 'raft-ref://message/c2/$_msg');
        expectPlace(window.main.last, '/s/demo/channel/c2?msg=$_msg');
        await _open(t, w, 'raft-ref://mention/user/bob');
        expectPlace(window.main.last, '/s/demo/channel/c1?profile=human:bob');
        expect(window.main, hasLength(3));
        expect(w.location.uri, here);
        await _open(t, w, 'raft-ref://channel/c1');
        expect(window.main, hasLength(3), reason: 'its own conversation');
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets(
      "sends an announcement's in-app address to the main window whole",
      (t) async {
        final (w, window, _) = await chatWindow(t);
        final here = w.location.uri;
        final external = <String>[];
        openAnnouncementInternalLink(
          t.element(find.byType(WorkspaceView)),
          w,
          '/settings/notifications',
          openExternal: external.add,
        );
        await settle(t);
        expectPlace(window.main.single, '/s/demo/settings/notifications');
        expect(external, isEmpty);
        expect(w.location.uri, here);
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets(
      'opens an outside link, plain or a card button, in the system browser, with no link menu to open it beside',
      (t) async {
        final (w, window, _) = await chatWindow(t);
        expect(await _open(t, w, 'https://example.com/page'), [
          'https://example.com/page',
        ]);
        expect(await _open(t, w, 'https://example.com/card', plain: true), [
          'https://example.com/card',
        ]);
        expect(
          desktopBrowserLinkAvailable(w, 'https://example.com/page', 'c1'),
          isFalse,
        );
        expect(window.main, isEmpty);
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );
  });

  group('a thread window', () {
    testWidgets(
      'keeps a link into its own thread and sends its conversation and others to the main window',
      (t) async {
        final window = ThreadWindowFixture('c1:m1', threadAt);
        final (w, _) = await mountThreadPage(
          t,
          window,
          at: Uri.parse(threadAt),
        );
        await openSideThread(t, w);
        await _open(t, w, '$_app/s/demo/channel/c1?msg=$_msg');
        expectPlace(window.main.single, '/s/demo/channel/c1?msg=$_msg');
        await _open(t, w, '$_app/s/demo/channel/c2?msg=$_msg');
        expectPlace(window.main.last, '/s/demo/channel/c2?msg=$_msg');
        expect(window.main, hasLength(2));
        expect(w.location.thread.toString(), 'c1:m1');
        expect(await _open(t, w, 'https://example.com/page'), [
          'https://example.com/page',
        ]);
        expect(window.main, hasLength(2));
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );
  });

  group('a legacy task named with its channel (review #836 B4)', () {
    // `#second #12` in a message: a pre-thread task of another channel.
    const ref = 'raft-ref://task/c2/12';
    const sent = '/s/demo/channel/c2?chatTab=tasks&legacyTask=c2:task-12';
    void route(MessageAdapter api) =>
        api.routes['GET /tasks/channel/c2/number/12'] = (_) => {
          'task': {
            'id': 'task-12',
            'channelId': 'c2',
            'taskNumber': 12,
            'title': 'An old task',
            'status': 'todo',
            'isLegacy': true,
          },
        };

    /// Opens [ref] as the timeline's own message presentation does (with its
    /// task opener and navigation).
    Future<void> openRef(WidgetTester t) async {
      final shown = find.byType(MessagePresentation).first;
      await t.runAsync(
        () => t.widget<MessagePresentation>(shown).open(t.element(shown), ref),
      );
      await settle(t);
    }

    testWidgets(
      'opens in the main window at its Tasks tab; a chat window keeps its conversation',
      (t) async {
        final window = ChatWindowFixture('c1', '/s/demo/channel/c1');
        final (w, api) = await mountWorkspace(t, window);
        route(api);
        await t.runAsync(() => w.selectChannel(w.channel!, navigate: false));
        await settle(t);
        final here = w.location.uri;
        await openRef(t);
        expect(window.main, hasLength(1), reason: 'one place, sent whole');
        expectPlace(window.main.single, sent);
        expect(w.location.uri, here);
        expect(w.channel?.id, 'c1', reason: 'no other channel is opened here');
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets(
      'opens in the main window at its Tasks tab; a thread window keeps its thread',
      (t) async {
        final window = ThreadWindowFixture('c1:m1', threadAt);
        final (w, api) = await mountThreadPage(
          t,
          window,
          at: Uri.parse(threadAt),
        );
        route(api);
        await openSideThread(t, w);
        await openRef(t);
        expect(window.main, hasLength(1), reason: 'one place, sent whole');
        expectPlace(window.main.single, sent);
        expect(w.location.thread.toString(), 'c1:m1');
        expect(w.threadIdentity?.parentMessageId, 'm1');
        expect(w.channel?.id, 'c1', reason: 'no other channel is opened here');
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );
  });

  group('a short message id (8 hex) in the main window (review #836 B2)', () {
    // The server's canonical id for the short one (GET /messages/context
    // answers `targetMessageId` and rows with full ids; Web threadLinkIds.ts).
    const full = 'a1b2c3d4-0000-4000-8000-000000000001';

    /// The real main window (RaftApp, its content coordinator) on server
    /// "demo" at its first channel, in [windows]; c2 is [listed] in its
    /// sidebar or only readable. Its close disposes the coordinator.
    Future<(RootFixture, Future<void> Function())> mainWindow(
      WidgetTester t, {
      DesktopWindows? windows,
      required bool listed,
    }) async {
      final notifications = _QuietNotifications();
      final coordinator = NativeContentCoordinator(
        ownsSystemIntegration: false,
        notifications: notifications,
        dockUnread: MacOSDockUnread(platform: TargetPlatform.android),
      );
      final f = RootFixture(contentOverride: coordinator);
      f.servers.add({
        'id': 's1',
        'name': 'Demo',
        'slug': 'demo',
        'role': 'owner',
      });
      const c2 = {
        'id': 'c2',
        'serverId': 's1',
        'name': 'second',
        'type': 'channel',
        'joined': true,
        'latestSeq': '7',
      };
      Map<String, dynamic> row(String id, String channel) => {
        'id': id,
        'channelId': channel,
        'seq': '7',
        'senderId': 'bob',
        'senderName': 'Bob',
        'content': 'Linked message',
        'createdAt': '2026-11-30T00:00:00Z',
      };
      final routes = f.overrides;
      routes['GET /channels'] = (_) => [
        {
          'id': 'cs1',
          'name': 'general-s1',
          'type': 'channel',
          'serverId': 's1',
          'joined': true,
          'latestSeq': '1',
        },
        if (listed) c2,
      ];
      routes['GET /servers/s1/members'] = (_) => [];
      routes['GET /servers/s1/setup'] = (_) => {
        'phase': 'ready',
        'blocksChat': false,
      };
      for (final (id, top) in [('cs1', 'ms1'), ('c2', full)]) {
        routes['GET /messages/channel/$id'] = (_) => {
          'messages': [row(top, id)],
          'hasMore': false,
          'hasNewer': false,
        };
        routes['POST /channels/$id/read'] = (_) => {};
      }
      routes['GET /channels/c2'] = (_) => c2;
      routes['GET /channels/c2/members'] = (_) => {
        'humans': [],
        'agents': [],
        'externalMembers': [],
      };
      routes['GET /messages/context/$_msg'] = (_) => {
        'channelId': 'c2',
        'targetMessageId': full,
        'hasOlder': false,
        'hasNewer': false,
        'messages': [row(full, 'c2')],
      };
      await f.mount(
        t,
        'light',
        1280,
        uri: Uri(path: '/s/demo/channel/cs1'),
        desktopWindows: windows,
      );
      Future<void> close() async {
        await f.close(t);
        var closed = false;
        final closing = Future.wait([
          coordinator.dispose(),
          coordinator.dockUnread.dispose(),
          f.content.dispose(),
        ]).whenComplete(() => closed = true);
        for (var i = 0; i < 30 && !closed; i++) {
          await f.flush(t);
        }
        await closing;
        notifications.dispose();
      }

      return (f, close);
    }

    void expectOpened(RootFixture f, WidgetTester t) {
      final w = f.workspace(t);
      expect(find.byType(MessageLinkUnavailable), findsNothing);
      expect(w.navigation.messageLinkFailure, isNull);
      expect(w.location.entityId, 'c2');
      expect(w.channel?.id, 'c2');
      expect(w.messageDomain.messages.map((m) => m.id), contains(full));
    }

    for (final listed in [false, true]) {
      final shown = listed ? 'listed' : 'not loaded';
      testWidgets(
        'sent from a chat window to a conversation $shown there opens it',
        (t) async {
          // The chat window sends the link whole.
          final window = ChatWindowFixture('c1', '/s/demo/channel/c1');
          final (w, _) = await mountWorkspace(t, window);
          await _open(t, w, '$_app/s/demo/channel/c2?msg=$_msg');
          final sent = window.main.single;
          expectPlace(sent, '/s/demo/channel/c2?msg=$_msg');
          await unmount(t);
          // The real main window takes it from the broker.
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
          final (f, close) = await mainWindow(
            t,
            windows: broker,
            listed: listed,
          );
          expect(f.workspace(t).server!.id, 's1');
          final opened = await t.runAsync(
            () => broker.openObject(
              ObjectWindowRequest(
                serverId: 's1',
                slug: 'demo',
                kind: ObjectWindowKind.chat,
                key: 'c1',
                location: Uri(path: '/s/demo/channel/c1'),
              ),
            ),
          );
          expect(opened, ObjectWindowOpenResult.opened);
          final navigating = broker.navigateMain(peers.single.id, sent);
          await f.flush(t);
          await t.runAsync(() => navigating);
          await f.flush(t);
          expectOpened(f, t);
          await close();
          await t.runAsync(() async {
            await broker.dispose();
            for (final peer in peers) {
              await peer.stream.close();
            }
          });
        },
        variant: TargetPlatformVariant.only(TargetPlatform.linux),
      );

      testWidgets(
        'opened as an app link with no object window, to a conversation $shown, opens it',
        (t) async {
          final (f, close) = await mainWindow(t, listed: listed);
          await f.pushUri(t, '/s/demo/channel/c2?msg=$_msg');
          await f.flush(t);
          expectOpened(f, t);
          await close();
        },
        variant: TargetPlatformVariant.only(TargetPlatform.linux),
      );
    }
  });
}

class _QuietNotifications extends NativeNotificationService {
  @override
  Future<void> bindAuthenticatedWorkspace(String? scope) async {}

  @override
  Future<void> detachWorkspace(String? account) async {}
}
