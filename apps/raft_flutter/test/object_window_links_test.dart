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
import 'package:raft_flutter/features/message_presentation.dart';
import 'package:raft_flutter/features/web_link_open.dart';
import 'package:raft_flutter/features/workspace_view.dart';

import 'chat_object_window_routing_test.dart' show expectPlace;
import 'chat_object_window_test.dart'
    show ChatWindowFixture, mountWorkspace, settle, unmount;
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
}
