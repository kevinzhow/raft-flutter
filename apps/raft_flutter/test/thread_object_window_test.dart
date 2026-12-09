// Thread object windows, the UI half (Web 1.45 threadWindowOpening.ts,
// ThreadObjectWindows.tsx, ThreadPanelHeader.tsx, MessageItem.tsx,
// useThreadsInboxOpen.ts, InboxContextMenu.tsx): opening from the side
// thread's menu, a message's replies and Activity, the window's shell, its
// navigation rule and its title.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/beside_memory.dart';
import 'package:raft_flutter/data/device_preferences.dart';
import 'package:raft_flutter/data/raft_location.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/data/workspace_entity_directory.dart'
    show WorkspaceEntityKind;
import 'package:raft_flutter/features/beside_memory_sync.dart';
import 'package:raft_flutter/data/raft_permalink.dart';
import 'package:raft_flutter/features/artifacts/artifact_models.dart';
import 'package:raft_flutter/features/artifacts/artifact_place.dart';
import 'package:raft_flutter/features/artifacts/artifact_viewer_page.dart'
    show ArtifactWorkspaceViewer;
import 'package:raft_flutter/features/channel_artifact_place.dart';
import 'package:raft_flutter/features/chat_view.dart' show RaftChatView;
import 'package:raft_flutter/features/quoted_message_preview.dart';
import 'package:raft_flutter/features/thread_object_window.dart';
import 'package:raft_flutter/features/workspace_view.dart';
import 'package:raft_flutter/platform/app_services.dart';
import 'package:raft_flutter/platform/content_coordinator.dart';
import 'package:raft_flutter/platform/desktop_object_windows.dart';
import 'package:raft_flutter/platform/desktop_windows.dart';
import 'package:raft_flutter/platform/macos_dock_unread.dart';
import 'package:raft_flutter/platform/native_notifications.dart';
import 'package:raft_flutter/platform/window_title.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'chat_object_window_test.dart'
    show ChatWindowFixture, HostFixture, clickWith, ctrl, settle, unmount;
import 'app_global_server_selector_test.dart' show RootFixture;
import 'chat_object_window_routing_test.dart' show expectPlace;
import 'desktop_server_windows_test.dart' show WindowsFixture;
import 'message_presentation_test.dart' show MessageAdapter;
import 'workspace_source_location_contract_test.dart' show pageFixture;

/// A thread window's engine on the thread [key] at [location].
class ThreadWindowFixture extends ChatWindowFixture {
  ThreadWindowFixture(super.key, super.location, {super.server})
    : _object = ObjectWindowRoute(
        kind: ObjectWindowKind.thread,
        key: key,
        location: Uri.parse(location),
      );
  final ObjectWindowRoute _object;
  @override
  ObjectWindowRoute get object => _object;
}

typedef Page = (WorkspaceController, MessageAdapter);

Map<String, dynamic> message(String id, String channel, {String? text}) => {
  'id': id,
  'channelId': channel,
  'seq': id == 'm1' ? '5' : '1',
  'senderId': 'bob',
  'content': text ?? 'hi $id',
  'createdAt': '2026-11-30T00:00:00Z',
};

/// A thread on c1's message m1 (thread channel t1, replies r1 and r2) and the
/// Activity rows for it, for c2 and for a task's conversation.
const threadRow = <String, dynamic>{
  'kind': 'thread',
  'threadChannelId': 't1',
  'parentChannelId': 'c1',
  'parentChannelName': 'test',
  'parentChannelType': 'channel',
  'parentMessageId': 'm1',
  'parentMessagePreview': 'Parent here',
  'latestActivityPreview': 'A reply',
  'unreadCount': 1,
  'firstUnreadMessageId': 'r2',
  'latestActivityMessageId': 'r2',
};
const channelRow = <String, dynamic>{
  'kind': 'channel',
  'channelId': 'c2',
  'channelName': 'second',
  'lastMessagePreview': 'Second channel',
  'unreadCount': 0,
  'lastMessageId': 'm-c2',
};
final taskRow = <String, dynamic>{
  ...threadRow,
  'threadChannelId': 'task-conv',
  'conversationKind': 'task',
  'taskId': 'task-1',
  'parentMessageId': 'tm',
  'parentMessagePreview': 'A task',
};

/// A desktop WorkspaceView on c1 of "demo" in [windows], at [section]
/// (`chat`, or `activity` listing [inbox]). [flag] answers
/// chat_object_window_v0.
Future<Page> mountThreadPage(
  WidgetTester t,
  DesktopWindows windows, {
  bool flag = true,
  String section = 'chat',
  List<Map<String, dynamic>> inbox = const [],
  Uri? at,
  Size size = const Size(1280, 800),
  void Function(WorkspaceController w)? seed,
  StreamController<RaftEvent>? live,
}) async {
  final (w, api) = await pageFixture(t, section: section, live: live);
  seed?.call(w);
  final c2 = RaftChannel({'id': 'c2', 'name': 'second', 'joined': true});
  w.channels = [w.channel!, c2];
  w.dms = [
    RaftChannel({
      'id': 'd1',
      'name': 'dm',
      'type': 'dm',
      'peerType': 'user',
      'peerId': 'bob',
      'peerDisplayName': 'Bob',
    }),
  ];
  api.routes['GET /agents'] = (_) => [];
  api.routes['GET /servers/s1/members'] = (_) => [];
  api.routes['GET /servers/unread-summary'] = (_) => [];
  api.routes['GET /channels/inbox'] = (_) => {'items': inbox};
  api.routes['GET /messages/channel/c1'] = (_) => {
    'messages': [message('m1', 'c1', text: 'Parent here')],
  };
  api.routes['GET /messages/channel/c2'] = (_) => {
    'messages': [message('m-c2', 'c2')],
  };
  api.routes['GET /messages/channel/t1'] = (_) => {
    'messages': [message('r1', 't1'), message('r2', 't1')],
  };
  api.routes['GET /channels/c1/threads/m1'] = (_) => {'threadChannelId': 't1'};
  api.routes['GET /messages/context/m1'] = (_) => {
    'messages': [message('m1', 'c1', text: 'Parent here')],
  };
  api.routes['POST /channels/c2/read'] = (_) => {};
  api.routes['POST /feature-flags/evaluate'] = (_) => {
    'evaluations': [
      {'key': 'chat_object_window_v0', 'enabled': flag},
    ],
  };
  if (at != null) w.navigation.navigate(RaftLocation.fromUri(at));
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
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
  // Its messages, without a navigation of their own, and m1's replies.
  await t.runAsync(() => w.selectChannel(w.channel!, navigate: false));
  w.messageDomain.threadSummaries['m1'] = {
    'threadChannelId': 't1',
    'replyCount': 2,
    'unreadCount': 1,
    'firstUnreadMessageId': 'r2',
  };
  w.messageDomain.context.changed();
  await settle(t);
  return (w, api);
}

/// Opens the thread on m1 beside c1 and waits for its replies.
Future<void> openSideThread(WidgetTester t, WorkspaceController w) async {
  await t.runAsync(
    () => w.openThreadIdentity(parentChannelId: 'c1', parentMessageId: 'm1'),
  );
  await settle(t);
}

final threadHeader = find.byKey(const Key('workspace-thread-header'));
final popOut = find.byKey(const Key('thread-open-in-new-window'));
final badge = find.byKey(const ValueKey('thread-replies-badge-m1'));
final threadMenu = find.byKey(const Key('thread-options'));
const threadAt = '/s/demo/channel/c1?thread=c1%3Am1';

void main() {
  group('the side thread menu', () {
    testWidgets(
      'Open in new window opens the thread in its window and closes it here',
      (t) async {
        final host = HostFixture();
        final (w, _) = await mountThreadPage(t, host);
        await openSideThread(t, w);
        expect(threadHeader, findsOneWidget);
        await t.tap(threadMenu);
        await t.pumpAndSettle();
        expect(popOut, findsOneWidget);
        expect(
          find.descendant(
            of: popOut,
            matching: find.text('Open in new window'),
          ),
          findsOneWidget,
        );
        await t.tap(popOut);
        await settle(t);
        final request = host.requests.single;
        expect(request.kind, ObjectWindowKind.thread);
        expect(request.key, 'c1:m1');
        expect(request.serverId, 's1');
        expect(request.location, Uri.parse(threadAt));
        expect(request.opener, isNotNull, reason: 'focus comes back here');
        expect(w.location.thread, isNull, reason: 'the side thread closed');
        expect(threadHeader, findsNothing);
        expect(w.channel!.id, 'c1');

        // An already open window comes forward: the side thread closes too.
        host.result = ObjectWindowOpenResult.raised;
        await openSideThread(t, w);
        await t.tap(threadMenu);
        await t.pumpAndSettle();
        await t.tap(popOut);
        await settle(t);
        expect(host.requests, hasLength(2));
        expect(w.location.thread, isNull);
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets(
      'a window that cannot open, or past the limit, leaves the thread here',
      (t) async {
        final host = HostFixture()..result = ObjectWindowOpenResult.failed;
        final (w, _) = await mountThreadPage(t, host);
        await openSideThread(t, w);
        await t.tap(threadMenu);
        await t.pumpAndSettle();
        await t.tap(popOut);
        await settle(t);
        expect(host.requests, hasLength(1));
        expect(w.location.thread.toString(), 'c1:m1');
        host.result = ObjectWindowOpenResult.limit;
        await t.tap(threadMenu);
        await t.pumpAndSettle();
        await t.tap(popOut);
        await settle(t);
        expect(
          find.text('You can open up to $maxObjectWindows windows at once'),
          findsOneWidget,
        );
        expect(w.location.thread.toString(), 'c1:m1');
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    for (final (name, flag, host) in [
      ('the flag off', false, true),
      ('no object windows here (a child window)', true, false),
    ]) {
      testWidgets('with $name the menu has no Open in new window', (t) async {
        final (w, _) = await mountThreadPage(
          t,
          host ? HostFixture() : WindowsFixture(),
          flag: flag,
        );
        await openSideThread(t, w);
        await t.tap(threadMenu);
        await t.pumpAndSettle();
        expect(find.text('Search in thread'), findsOneWidget);
        expect(popOut, findsNothing);
        await unmount(t);
      }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
    }
  });

  group("a message's replies", () {
    testWidgets(
      'Ctrl-click opens the thread in its window, focused on the first unread reply; a plain click opens it here',
      (t) async {
        final host = HostFixture();
        final (w, _) = await mountThreadPage(t, host);
        expect(badge, findsOneWidget);
        await clickWith(t, badge, [ctrl]);
        final request = host.requests.single;
        expect(request.kind, ObjectWindowKind.thread);
        expect(request.key, 'c1:m1');
        expect(
          request.location,
          Uri.parse('/s/demo/channel/c1?thread=c1%3Am1&msg=r2'),
        );
        expect(w.location.thread, isNull, reason: 'nothing opens here');
        await t.runAsync(() async {
          await t.tap(badge);
          await Future<void>.delayed(const Duration(milliseconds: 30));
        });
        await settle(t);
        expect(host.requests, hasLength(1));
        expect(w.location.thread.toString(), 'c1:m1');
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets('with the flag off a Ctrl-click opens the thread here', (
      t,
    ) async {
      final host = HostFixture();
      final (w, _) = await mountThreadPage(t, host, flag: false);
      await t.runAsync(() async {
        await t.sendKeyDownEvent(ctrl);
        await t.tap(badge);
        await t.sendKeyUpEvent(ctrl);
        await Future<void>.delayed(const Duration(milliseconds: 30));
      });
      await settle(t);
      expect(host.requests, isEmpty);
      expect(w.location.thread.toString(), 'c1:m1');
      await unmount(t);
    }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
  });

  group('Activity', () {
    final threadKey = find.byKey(const ValueKey('activity-thread-t1'));
    final channelKey = find.byKey(const ValueKey('activity-channel-c2'));
    final taskKey = find.byKey(const ValueKey('activity-thread-task-conv'));
    final menuItem = find.byKey(
      const ValueKey('activity-menu-open-in-new-window'),
    );

    testWidgets(
      'Ctrl-click opens a thread row in a thread window and a channel row in a chat window; a task row opens here',
      (t) async {
        final host = HostFixture();
        final (w, _) = await mountThreadPage(
          t,
          host,
          section: 'activity',
          inbox: [threadRow, channelRow, taskRow],
        );
        expect(threadKey, findsOneWidget);
        await clickWith(t, threadKey, [ctrl]);
        expect(host.requests, hasLength(1));
        expect(host.requests.last.kind, ObjectWindowKind.thread);
        expect(host.requests.last.key, 'c1:m1');
        expect(
          host.requests.last.location,
          Uri.parse('/s/demo/channel/c1?thread=c1%3Am1&msg=r2'),
        );
        expect(host.requests.last.opener, isNotNull);
        expect(w.location.route, RaftRoute.activity, reason: 'stays here');
        expect(w.location.thread, isNull);

        await clickWith(t, channelKey, [ctrl]);
        expect(host.requests, hasLength(2));
        expect(host.requests.last.kind, ObjectWindowKind.chat);
        expect(host.requests.last.key, 'c2');
        expect(host.requests.last.location, Uri(path: '/s/demo/channel/c2'));
        expect(w.location.content, isNull);

        // A task's conversation has no thread window.
        await clickWith(t, taskKey, [ctrl]);
        expect(host.requests, hasLength(2));
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets(
      'the row menu has Open in new window with the platform hint, but not for a task',
      (t) async {
        final host = HostFixture();
        await mountThreadPage(
          t,
          host,
          section: 'activity',
          inbox: [threadRow, channelRow, taskRow],
        );
        await t.tap(threadKey, buttons: kSecondaryMouseButton);
        await t.pumpAndSettle();
        expect(menuItem, findsOneWidget);
        expect(
          find.descendant(of: menuItem, matching: find.text('Ctrl+Click')),
          findsOneWidget,
        );
        await t.tap(menuItem);
        await settle(t);
        expect(host.requests.single.key, 'c1:m1');
        await t.tap(channelKey, buttons: kSecondaryMouseButton);
        await t.pumpAndSettle();
        await t.tap(menuItem);
        await settle(t);
        expect(host.requests.last.key, 'c2');
        await t.tap(taskKey, buttons: kSecondaryMouseButton);
        await t.pumpAndSettle();
        expect(find.text('Mark as Done'), findsOneWidget, reason: 'menu');
        expect(menuItem, findsNothing);
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets(
      'the thread opened beside the list pops out from its menu and closes there',
      (t) async {
        final host = HostFixture();
        final (w, _) = await mountThreadPage(
          t,
          host,
          section: 'activity',
          inbox: [threadRow],
        );
        await clickWith(t, threadKey, const []);
        expect(threadHeader, findsOneWidget);
        await t.tap(threadMenu);
        await t.pumpAndSettle();
        await t.tap(popOut);
        await settle(t);
        expect(host.requests.single.key, 'c1:m1');
        expect(threadHeader, findsNothing);
        expect(w.location.route, RaftRoute.activity);
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    for (final menu in [false, true]) {
      testWidgets(
        '${menu ? 'its menu' : 'a Ctrl-click'} on a thread row open beside the list closes it there (review #834 B2)',
        (t) async {
          final host = HostFixture();
          final (w, _) = await mountThreadPage(
            t,
            host,
            section: 'activity',
            inbox: [threadRow],
          );
          await clickWith(t, threadKey, const []);
          expect(threadHeader, findsOneWidget);
          expect(w.location.thread.toString(), 'c1:m1');
          if (menu) {
            await t.tap(threadKey, buttons: kSecondaryMouseButton);
            await t.pumpAndSettle();
            await t.tap(menuItem);
            await settle(t);
          } else {
            await clickWith(t, threadKey, [ctrl]);
          }
          expect(host.requests.single.key, 'c1:m1');
          expect(threadHeader, findsNothing);
          expect(w.location.route, RaftRoute.activity);
          expect(w.location.thread, isNull);
          expect(w.location.content, isNull);
          expect(w.threadIdentity, isNull);
          await unmount(t);
        },
        variant: TargetPlatformVariant.only(TargetPlatform.linux),
      );
    }

    testWidgets(
      'its menu opens the row here when no window opens, and only says so past the limit (review #834 B3)',
      (t) async {
        final host = HostFixture()..result = ObjectWindowOpenResult.limit;
        final (w, _) = await mountThreadPage(
          t,
          host,
          section: 'activity',
          inbox: [threadRow],
        );
        Future<void> openInNewWindow() async {
          await t.tap(threadKey, buttons: kSecondaryMouseButton);
          await t.pumpAndSettle();
          await t.tap(menuItem);
          await settle(t);
        }

        await openInNewWindow();
        expect(host.requests, hasLength(1));
        expect(w.location.thread, isNull, reason: 'the toast, no open');
        expect(
          find.text('You can open up to $maxObjectWindows windows at once'),
          findsOneWidget,
        );

        host.result = ObjectWindowOpenResult.failed;
        await openInNewWindow();
        expect(host.requests, hasLength(2));
        expect(w.location.thread.toString(), 'c1:m1', reason: 'opened here');
        expect(threadHeader, findsOneWidget);
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets(
      'only a mouse Ctrl-click opens a row in a window, never a key or a touch (review #834 B4)',
      (t) async {
        final host = HostFixture();
        final (w, _) = await mountThreadPage(
          t,
          host,
          section: 'activity',
          inbox: [threadRow, channelRow],
        );
        // A press that leaves the row opens nothing.
        final drag = await t.startGesture(
          t.getCenter(threadKey),
          kind: PointerDeviceKind.mouse,
        );
        await drag.moveBy(const Offset(0, 500));
        await drag.up();
        await settle(t);
        expect(w.location.content, isNull);
        // Activated from the keyboard with Ctrl held, the focused row opens
        // here. (The default Enter and Space shortcuts take no modifier, so
        // the activation is invoked as theirs is.)
        final trigger = t
            .widget<RaftInteractive>(
              find.descendant(
                of: threadKey,
                matching: find.byKey(const ValueKey('inbox-item-open')),
              ),
            )
            .focusNode!;
        trigger.requestFocus();
        await t.pump();
        await t.sendKeyDownEvent(ctrl);
        Actions.invoke(trigger.context!, const ActivateIntent());
        await t.sendKeyUpEvent(ctrl);
        await settle(t);
        expect(host.requests, isEmpty, reason: 'a key opens no window');
        expect(w.location.thread.toString(), 'c1:m1');
        // A touch with Ctrl held opens the row here too.
        await t.sendKeyDownEvent(ctrl);
        await t.tap(channelKey);
        await t.sendKeyUpEvent(ctrl);
        await settle(t);
        expect(host.requests, isEmpty, reason: 'a touch opens no window');
        expect(w.location.content?.id, 'c2');
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets(
      'with the flag off a Ctrl-click opens the row here and the menu has no Open in new window',
      (t) async {
        final host = HostFixture();
        final (w, _) = await mountThreadPage(
          t,
          host,
          flag: false,
          section: 'activity',
          inbox: [threadRow],
        );
        await t.tap(threadKey, buttons: kSecondaryMouseButton);
        await t.pumpAndSettle();
        expect(find.text('Mark as Done'), findsOneWidget);
        expect(menuItem, findsNothing);
        await t.sendKeyEvent(LogicalKeyboardKey.escape);
        await t.pumpAndSettle();
        await clickWith(t, threadKey, [ctrl]);
        expect(host.requests, isEmpty);
        expect(w.location.thread.toString(), 'c1:m1');
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );
  });

  group('the thread window', () {
    ThreadWindowFixture window() => ThreadWindowFixture('c1:m1', threadAt);

    testWidgets(
      'is the thread alone: its header with Open in main window and no Close, its replies and composer, no conversation, sidebar, rail or top bar',
      (t) async {
        final thread = window();
        final (w, _) = await mountThreadPage(
          t,
          thread,
          at: Uri.parse(threadAt),
        );
        await openSideThread(t, w);
        expect(threadHeader, findsOneWidget);
        expect(
          find.byKey(const Key('thread-window-open-in-main')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('thread-close')), findsNothing);
        expect(find.byKey(const Key('thread-focus-mode')), findsNothing);
        // The place is the window's title, not a link in the header.
        expect(
          find.byKey(const Key('thread-header-channel-link')),
          findsNothing,
        );
        expect(find.byKey(const Key('thread-header-reply-count')), findsOne);
        expect(find.text('hi r1'), findsOneWidget);
        expect(find.byType(RaftComposer), findsOneWidget);
        expect(find.byKey(const Key('workspace-channel-header')), findsNothing);
        expect(find.byKey(const Key('workspace-sidebar-panel')), findsNothing);
        expect(find.byKey(const Key('topbar-workspace')), findsNothing);
        expect(find.byType(RaftWorkspaceRail), findsNothing);
        final layout = t.widget<RaftAdaptiveWorkspace>(
          find.byType(RaftAdaptiveWorkspace),
        );
        expect(layout.threadOnly, isTrue);
        expect(layout.railVisible, isFalse);
        // Its conversation is never on screen to be read.
        expect(w.messageDomain.presentation.mainPresented, isFalse);
        expect(w.messageDomain.presentation.threadPresented, isTrue);
        // Escape leaves the thread as it is.
        await t.sendKeyEvent(LogicalKeyboardKey.escape);
        await settle(t);
        expect(w.location.thread.toString(), 'c1:m1');
        expect(threadHeader, findsOneWidget);
        expect(thread.main, isEmpty);
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets(
      'Open in main window sends the thread with its reply to focus; View in channel sends the parent message and the window stays',
      (t) async {
        final thread = window();
        final (w, _) = await mountThreadPage(
          t,
          thread,
          at: Uri.parse(threadAt),
        );
        await openSideThread(t, w);
        await t.tap(threadMenu);
        await t.pumpAndSettle();
        expect(popOut, findsNothing, reason: 'it is the window');
        await t.tap(find.text('View in channel'));
        await settle(t);
        expect(thread.main, [Uri.parse('/s/demo/channel/c1?msg=m1')]);
        expect(thread.inMain, isEmpty);
        expect(w.location.thread.toString(), 'c1:m1');

        await t.tap(find.byKey(const Key('thread-window-open-in-main')));
        await settle(t);
        expect(thread.inMain, [Uri.parse(threadAt)]);
        // A reply still to focus goes along.
        w.navigation.navigate(w.location.withQuery({'msg': 'r2'}));
        await t.tap(find.byKey(const Key('thread-window-open-in-main')));
        await settle(t);
        expect(
          thread.inMain.last,
          Uri.parse('/s/demo/channel/c1?thread=c1%3Am1&msg=r2'),
        );
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets(
      'its conversation, another one, a profile or search goes to the main window; this window keeps its thread',
      (t) async {
        final thread = window();
        final (w, _) = await mountThreadPage(
          t,
          thread,
          at: Uri.parse(threadAt),
        );
        await openSideThread(t, w);
        final here = w.location.uri;
        // A reply in it stays.
        w.navigation.navigate(w.location.withQuery({'msg': 'r1'}));
        expect(thread.main, isEmpty);
        w.navigation.navigate(RaftLocation.fromUri(here));

        w.openProfile(RaftProfileKind.human, 'bob');
        await settle(t);
        final profile = RaftLocation.fromUri(thread.main.single);
        expect(profile.uri.path, '/s/demo/channel/c1');
        expect(profile.profile?.id, 'bob');
        expect(profile.thread, isNull, reason: 'the thread is here');
        expect(w.location.profile, isNull);

        await w.selectChannel(w.channels.last);
        await settle(t);
        expect(thread.main.last, Uri(path: '/s/demo/channel/c2'));

        w.navigation.navigate(w.location.withQuery({'thread': null}));
        expect(thread.main.last, Uri(path: '/s/demo/channel/c1'));

        w.setSection('search');
        await settle(t);
        expect(thread.main.last.path, '/s/demo/search');
        expect(thread.main, hasLength(4));
        expect(w.location.uri, here);
        expect(w.location.thread.toString(), 'c1:m1');
        expect(threadHeader, findsOneWidget);
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets(
      'a task over the thread goes to the main window on its conversation, without the thread; Ctrl+K searches there',
      (t) async {
        final thread = window();
        final (w, _) = await mountThreadPage(
          t,
          thread,
          at: Uri.parse(threadAt),
        );
        await openSideThread(t, w);
        final here = w.location.uri;
        final task = w.location.withQuery({'task': 'c1:task:t9'}).uri;
        w.navigation.navigate(RaftLocation.fromUri(task));
        expectPlace(thread.main.single, '/s/demo/channel/c1?task=c1:task:t9');
        expect(w.location.uri, here);

        await t.sendKeyDownEvent(ctrl);
        await t.sendKeyEvent(LogicalKeyboardKey.keyK);
        await t.sendKeyUpEvent(ctrl);
        await settle(t);
        expect(thread.main.last.path, '/s/demo/search');
        expect(thread.main.last.queryParameters, isEmpty);
        expect(find.byKey(const Key('quick-switcher')), findsNothing);
        expect(w.location.uri, here);
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets(
      "another thread, here or in another conversation, and a permalink to one go to the main window whole; this window keeps its thread",
      (t) async {
        final thread = window();
        final (w, _) = await mountThreadPage(
          t,
          thread,
          at: Uri.parse(threadAt),
        );
        await openSideThread(t, w);
        final here = w.location.uri;
        await t.runAsync(
          () => openRaftPermalink(
            w,
            const RaftPermalink(
              routeKind: 'channel',
              serverSlug: 'demo',
              channelId: 'c2',
              messageId: 'r9',
              threadParentMessageId: 'm9',
            ),
          ),
        );
        await settle(t);
        expectPlace(
          thread.main.single,
          '/s/demo/channel/c2?thread=c2:m9&msg=r9',
        );
        for (final (channel, parent) in [('c2', 'm8'), ('c1', 'm5')]) {
          await t.runAsync(
            () => w.openThreadIdentity(
              parentChannelId: channel,
              parentMessageId: parent,
            ),
          );
          await settle(t);
          expectPlace(
            thread.main.last,
            '/s/demo/channel/$channel?thread=$channel:$parent',
          );
        }
        expect(thread.main, hasLength(3));
        expect(w.location.uri, here);
        expect(w.threadIdentity?.parentChannelId, 'c1');
        expect(w.threadIdentity?.parentMessageId, 'm1');
        expect(find.text('hi r1'), findsOneWidget);
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets(
      'a task, of this conversation or another, and an Artifact go to the main window without this thread',
      (t) async {
        final thread = window();
        final (w, _) = await mountThreadPage(
          t,
          thread,
          at: Uri.parse(threadAt),
        );
        await openSideThread(t, w);
        final here = w.location.uri;
        final replies = t.widget<RaftChatView>(
          find.byWidgetPredicate((x) => x is RaftChatView && x.thread),
        );
        for (final channel in ['c2', 'c1']) {
          replies.onTask!({'id': 't9', 'channelId': channel}, () async {});
          await settle(t);
          final sent = RaftLocation.fromUri(thread.main.last);
          expect(sent.uri.path, '/s/demo/channel/$channel');
          expect(sent.task.toString(), '$channel:task:t9');
          expect(sent.thread, isNull, reason: 'the thread stays here');
          expect(w.location.uri, here);
          expect(w.location.task, isNull);
        }
        await openWorkspaceArtifact(
          t.element(threadHeader),
          w,
          const ArtifactLinkTarget('pt_plan', 3),
        );
        await settle(t);
        expectPlace(
          thread.main.last,
          '/s/demo/channel/c1?artifact=pt_plan&version=3',
        );
        expect(ChannelArtifactPlace.of(w).forConversation('c1'), isNull);
        expect(thread.main, hasLength(3));
        expect(w.location.uri, here);
        expect(threadHeader, findsOneWidget);
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets(
      'an Artifact goes to the main window before its conversation loads (review #834 M1)',
      (t) async {
        final thread = window();
        final (w, _) = await mountThreadPage(
          t,
          thread,
          at: Uri.parse(threadAt),
        );
        w.channel = null;
        await openWorkspaceArtifact(
          t.element(threadHeader),
          w,
          const ArtifactLinkTarget('pt_plan', 3),
        );
        await settle(t);
        expectPlace(
          thread.main.single,
          '/s/demo/channel/c1?artifact=pt_plan&version=3',
        );
        expect(find.byType(ArtifactWorkspaceViewer), findsNothing);
        expect(threadHeader, findsOneWidget);
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets("never restores or rewrites the main window's beside memory", (
      t,
    ) async {
      await t.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        DevicePreferences.adopt(await SharedPreferences.getInstance());
      });
      addTearDown(DevicePreferences.reset);
      BesideMemoryStore store(WorkspaceController w) => BesideMemoryStore(
        origin: w.client.origin,
        userId: w.client.user!.id,
        serverId: w.server!.id,
      );
      const remembered = BesideState(
        profile: 'human:bob',
        front: BesideKind.profile,
      );
      final thread = window();
      final (w, _) = await mountThreadPage(
        t,
        thread,
        at: Uri.parse(threadAt),
        seed: (w) {
          store(w).remember('c1', remembered);
          BesideMemorySync.of(w).check = (w, state, cancel) async => {
            for (final kind in state.kinds) kind: BesideVisibility.visible,
          };
        },
      );
      await openSideThread(t, w);
      await settle(t);
      expect(thread.main, isEmpty);
      expect(w.location.profile, isNull);
      expect(store(w).recall('c1'), remembered);
      await unmount(t);
    }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

    testWidgets('narrow, it has no back button and Escape keeps the thread', (
      t,
    ) async {
      final thread = window();
      final (w, _) = await mountThreadPage(
        t,
        thread,
        at: Uri.parse(threadAt),
        size: const Size(600, 800),
      );
      await openSideThread(t, w);
      expect(
        find.byKey(const Key('workspace-mobile-detail-header')),
        findsOneWidget,
      );
      expect(find.text('hi r1'), findsOneWidget);
      expect(find.byKey(const Key('workspace-channel-header')), findsNothing);
      expect(find.byKey(const Key('mobile-detail-back')), findsNothing);
      expect(find.byKey(const Key('thread-back')), findsNothing);
      expect(find.byKey(const Key('thread-close')), findsNothing);
      expect(
        find.byKey(const Key('thread-window-open-in-main')),
        findsOneWidget,
      );
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(t);
      expect(w.location.thread.toString(), 'c1:m1');
      expect(thread.main, isEmpty);
      await unmount(t);
    }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

    testWidgets('is titled "Thread in <place> · <server>"', (t) async {
      final thread = window();
      final (w, api) = await mountThreadPage(
        t,
        thread,
        at: Uri.parse(threadAt),
      );
      expect(
        workspaceWindowTitle(w, object: thread.object),
        'Thread in #test · Alpha',
      );
      final dm = ObjectWindowRoute(
        kind: ObjectWindowKind.thread,
        key: 'd1:x',
        location: Uri.parse('/s/demo/dm/d1?thread=d1%3Ax'),
      );
      expect(workspaceWindowTitle(w, object: dm), 'Thread in @Bob · Alpha');
      // An agent's DM goes by the agent's current name (review #834 M4).
      w.dms = [
        ...w.dms,
        RaftChannel({
          'id': 'da',
          'name': 'dm-ada',
          'type': 'dm',
          'peerType': 'agent',
          'peerId': 'ag-1',
          'peerDisplayName': 'Ada Old',
        }),
      ];
      final agentDm = ObjectWindowRoute(
        kind: ObjectWindowKind.thread,
        key: 'da:x',
        location: Uri.parse('/s/demo/dm/da?thread=da%3Ax'),
      );
      expect(
        workspaceWindowTitle(w, object: agentDm),
        'Thread in @Ada Old · Alpha',
        reason: 'the DM, while the directory does not know the agent',
      );
      api.routes['GET /agents'] = (_) => [
        {'id': 'ag-1', 'name': 'ada', 'displayName': 'Ada Lovelace'},
      ];
      await t.runAsync(
        () =>
            w.entityDirectory.refresh(WorkspaceEntityKind.agents, force: true),
      );
      expect(
        workspaceWindowTitle(w, object: agentDm),
        'Thread in @Ada Lovelace · Alpha',
      );
      expect(
        workspaceWindowTitle(
          w,
          object: ObjectWindowRoute(
            kind: ObjectWindowKind.chat,
            key: 'da',
            location: Uri.parse('/s/demo/dm/da'),
          ),
        ),
        '@Ada Lovelace · Alpha',
      );
      final unknown = ObjectWindowRoute(
        kind: ObjectWindowKind.thread,
        key: 'gone:x',
        location: Uri.parse('/s/demo/channel/gone?thread=gone%3Ax'),
      );
      expect(workspaceWindowTitle(w, object: unknown), 'Thread · Alpha');
      w.channels = [
        ...w.channels,
        RaftChannel({
          'id': 'lg',
          'name': 'ada-lounge',
          'joined': true,
          'loungeAgentId': 'ada-id',
        }),
      ];
      final lounge = ObjectWindowRoute(
        kind: ObjectWindowKind.thread,
        key: 'lg:x',
        location: Uri.parse('/s/demo/channel/lg?thread=lg%3Ax'),
      );
      expect(
        workspaceWindowTitle(w, object: lounge),
        "Thread in ada's Lounge · Alpha",
      );
      expect(
        workspaceWindowTitle(
          w,
          object: thread.object,
          text: (source, [values = const {}]) => source == 'Thread in {place}'
              ? '${values['place']} 里的消息列'
              : source,
        ),
        '#test 里的消息列 · Alpha',
      );
      await unmount(t);
    }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
  });

  testWidgets(
    'the real app root opens a thread window at its thread, alone, sending nothing to the main window',
    (t) async {
      final f = RootFixture();
      final thread = ThreadWindowFixture(
        'cb:mb',
        '/s/beta/channel/cb?thread=cb%3Amb',
        server: 'b',
      );
      f.overrides['GET /channels/cb/threads/mb'] = (_) => {
        'threadChannelId': 'tb',
      };
      f.overrides['GET /messages/context/mb'] = (_) => {
        'messages': [message('mb', 'cb', text: 'Parent b')],
      };
      f.overrides['GET /messages/channel/tb'] = (_) => {
        'messages': [message('rb', 'tb', text: 'Reply b')],
      };
      f.overrides['POST /channels/tb/read'] = (_) => {};
      await f.mount(
        t,
        'light',
        1280,
        uri: thread.initialLocation,
        desktopWindows: thread,
      );
      await f.flush(t);
      final w = f.workspace(t);
      expect(w.server!.id, 'b');
      expect(w.location.thread.toString(), 'cb:mb');
      expect(w.threadIdentity?.parentMessageId, 'mb');
      expect(thread.main, isEmpty, reason: 'its startup stays here');
      expect(threadHeader, findsOneWidget);
      expect(
        find.byKey(const Key('thread-window-open-in-main')),
        findsOneWidget,
      );
      expect(find.text('Reply b'), findsOneWidget);
      expect(find.byKey(const Key('workspace-channel-header')), findsNothing);
      expect(find.byKey(const Key('workspace-sidebar-panel')), findsNothing);
      expect(find.byType(RaftWorkspaceRail), findsNothing);
      expect(
        workspaceWindowTitle(w, object: thread.object),
        'Thread in #general-b · Beta',
      );
      await f.close(t);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  group('history Back in a real object window (review #834 B1)', () {
    /// The platform's history Back: Alt+Left, or Cmd+[ on macOS.
    Future<void> historyBack(WidgetTester t) async {
      final mac = defaultTargetPlatform == TargetPlatform.macOS;
      final modifier = mac
          ? LogicalKeyboardKey.metaLeft
          : LogicalKeyboardKey.altLeft;
      await t.sendKeyDownEvent(modifier);
      await t.sendKeyEvent(
        mac ? LogicalKeyboardKey.bracketLeft : LogicalKeyboardKey.arrowLeft,
      );
      await t.sendKeyUpEvent(modifier);
    }

    /// The real app root in [window] with the real content coordinator,
    /// which takes a start location naming a message (`&msg=`) as a link.
    /// Its close unmounts the root and disposes the coordinator.
    Future<(RootFixture, Future<void> Function())> mountRoot(
      WidgetTester t,
      ChatWindowFixture window,
    ) async {
      final notifications = _QuietNotifications();
      final coordinator = NativeContentCoordinator(
        ownsSystemIntegration: false,
        notifications: notifications,
        dockUnread: MacOSDockUnread(platform: TargetPlatform.android),
      );
      final f = RootFixture(contentOverride: coordinator);
      Future<void> close() async {
        await f.close(t);
        // The fixture's own coordinator, unused here, is disposed too.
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

      f.overrides['GET /channels/cb'] = (_) => {
        'id': 'cb',
        'serverId': 'b',
        'name': 'general-b',
        'type': 'channel',
        'joined': true,
      };
      f.overrides['GET /channels/cb/threads/mb'] = (_) => {
        'threadChannelId': 'tb',
      };
      f.overrides['GET /messages/context/mb'] = (_) => {
        'messages': [message('mb', 'cb', text: 'Parent b')],
      };
      f.overrides['GET /messages/context/rc'] = (_) => {
        'messages': [message('rc', 'tb', text: 'Reply c')],
        'canonicalTarget': {
          'kind': 'thread',
          'messageId': 'rc',
          'threadParentMessageId': 'mb',
          'threadChannelId': 'tb',
        },
      };
      f.overrides['GET /messages/channel/tb'] = (_) => {
        'messages': [
          message('rb', 'tb', text: 'Reply b'),
          message('rc', 'tb', text: 'Reply c'),
        ],
      };
      f.overrides['POST /channels/tb/read'] = (_) => {};
      await f.mount(
        t,
        'light',
        1280,
        uri: window.initialLocation,
        desktopWindows: window,
      );
      await f.flush(t);
      return (f, close);
    }

    for (final at in [
      '/s/beta/channel/cb?thread=cb%3Amb',
      '/s/beta/channel/cb?thread=cb%3Amb&msg=rc',
    ]) {
      testWidgets('a thread window at $at stays on its thread', (t) async {
        final thread = ThreadWindowFixture('cb:mb', at, server: 'b');
        final (f, close) = await mountRoot(t, thread);
        final w = f.workspace(t);
        final before = w.location.uri;
        expect(w.location.thread.toString(), 'cb:mb');
        await historyBack(t);
        await f.flush(t);
        expect(w.location.uri, before, reason: 'Back never leaves it');
        expect(w.threadIdentity?.parentMessageId, 'mb');
        expect(threadHeader, findsOneWidget);
        expect(thread.main, isEmpty);
        await close();
      }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
    }

    testWidgets(
      'a thread window keeps its thread hold without owning the parent unread mark',
      (t) async {
        final thread = ThreadWindowFixture(
          'cb:mb',
          '/s/beta/channel/cb?thread=cb%3Amb',
          server: 'b',
        );
        final (f, close) = await mountRoot(t, thread);
        try {
          final w = f.workspace(t);
          expect(w.navigation.objectWindow, isTrue);
          expect(w.channel?.id, 'cb');
          expect(w.threadChannelId, 'tb');
          for (final id in ['cb', 'tb']) {
            f.adapter.routes['POST /channels/$id/unread'] = (_) => {
              'outcome': 'marked',
              'unreadCount': 0,
              'maxReadSeq': 1,
              'readStateVersion': 2,
            };
          }
          final reads = w.conversationReads;
          await t.runAsync(() async {
            await reads.markUnread('cb');
            await reads.markOpenThreadUnread('tb');
          });
          await f.flush(t);
          expect(reads.marks.contains('cb'), isTrue);
          expect(reads.queue.holdsManualUnread('cb'), isFalse);
          expect(reads.holdsOpenThreadUnread('tb'), isTrue);
        } finally {
          await close();
        }
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets('a thread window stays on its thread on Cmd+[', (t) async {
      final thread = ThreadWindowFixture(
        'cb:mb',
        '/s/beta/channel/cb?thread=cb%3Amb',
        server: 'b',
      );
      final (f, close) = await mountRoot(t, thread);
      final w = f.workspace(t);
      final before = w.location.uri;
      await historyBack(t);
      await f.flush(t);
      expect(w.location.uri, before);
      expect(w.threadIdentity?.parentMessageId, 'mb');
      expect(threadHeader, findsOneWidget);
      expect(thread.main, isEmpty);
      await close();
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

    testWidgets(
      'a chat window stays on its conversation, and steps back within it',
      (t) async {
        final chat = ChatWindowFixture('cb', '/s/beta/channel/cb', server: 'b');
        final (f, close) = await mountRoot(t, chat);
        final w = f.workspace(t);
        expect(w.location.uri.path, '/s/beta/channel/cb');
        await historyBack(t);
        await f.flush(t);
        expect(w.location.uri.path, '/s/beta/channel/cb');
        expect(
          find.byKey(const Key('workspace-channel-header')),
          findsOneWidget,
        );
        expect(chat.main, isEmpty);
        // A page of its own conversation is still a step back.
        final page = w.location.withQuery({'channelPage': 'settings:cb'});
        w.navigation.navigate(page);
        await f.flush(t);
        expect(w.location.uri, page.uri);
        await historyBack(t);
        await f.flush(t);
        expect(w.location.uri.path, '/s/beta/channel/cb');
        expect(w.location.channelPage, isNull);
        await close();
      },
      variant: TargetPlatformVariant({
        TargetPlatform.linux,
        TargetPlatform.macOS,
      }),
    );
  });

  test('locations and keys', () {
    final thread = ObjectWindowRoute(
      kind: ObjectWindowKind.thread,
      key: threadObjectWindowKey('c1', 'm1'),
      location: Uri.parse(threadAt),
    );
    expect(thread.key, 'c1:m1');
    expect(thread.within('demo'), isTrue);
    expect(
      threadObjectWindowShows(
        thread,
        RaftLocation.fromUri(Uri.parse(threadAt)),
      ),
      isTrue,
    );
    for (final other in [
      '/s/demo/channel/c1',
      '/s/demo/channel/c1?thread=c1%3Am2',
      '/s/demo/channel/c2?thread=c1%3Am1',
      '$threadAt&profile=human%3Abob',
      '$threadAt&task=c1%3Atask%3At9',
      '$threadAt&legacyTask=c1%3At9',
      '$threadAt&open=channel%3Ac1',
      '$threadAt&artifact=a1',
      '$threadAt&channelPage=settings%3Ac1',
      '/s/demo/search',
    ]) {
      expect(
        threadObjectWindowShows(thread, RaftLocation.fromUri(Uri.parse(other))),
        isFalse,
        reason: other,
      );
    }
    expect(canOpenActivityRowInNewWindow(threadRow), isTrue);
    expect(canOpenActivityRowInNewWindow(channelRow), isTrue);
    expect(
      canOpenActivityRowInNewWindow({...channelRow, 'kind': 'dm'}),
      isTrue,
    );
    expect(canOpenActivityRowInNewWindow(taskRow), isFalse);
    // An empty id names nothing to open (review #834 M2).
    expect(
      canOpenActivityRowInNewWindow({...channelRow, 'channelId': ''}),
      isFalse,
    );
    expect(
      canOpenActivityRowInNewWindow({...threadRow, 'parentChannelId': ''}),
      isFalse,
    );
    expect(
      canOpenActivityRowInNewWindow({...threadRow, 'parentMessageId': ''}),
      isFalse,
    );
    expect(canOpenActivityRowInNewWindow({'kind': 'object'}), isFalse);
    expect(canOpenActivityRowInNewWindow({'kind': 'mention_action'}), isFalse);
  });
}

class _QuietNotifications extends NativeNotificationService {
  @override
  Future<void> bindAuthenticatedWorkspace(String? scope) async {}

  @override
  Future<void> detachWorkspace(String? account) async {}
}
