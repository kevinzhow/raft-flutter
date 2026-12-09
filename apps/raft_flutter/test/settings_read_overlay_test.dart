import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/user_activity.dart';
import 'package:raft_flutter/features/channel_details_host.dart';
import 'package:raft_flutter/features/channel_side_cards.dart';
import 'package:raft_flutter/features/channel_side_store.dart';
import 'package:raft_flutter/platform/content_coordinator.dart';

import 'app_global_server_selector_test.dart' show RootFixture;
import 'chat_focus_receipt_test.dart' show paintedMessage;
import 'desktop_server_window_root_test.dart' show ObjectStartupWindow;

const _conversation = '/s/beta/channel/cb';

enum _Cover { resizedSettings, mediumSettings, files, tasks, profile, task }

Map<String, dynamic> _message(int seq) => {
  'id': 'read-$seq',
  'channelId': 'cb',
  'seq': '$seq',
  'senderId': 'bob',
  'senderType': 'user',
  'senderName': 'Bob',
  'content': 'Conversation message $seq',
  'createdAt': '2026-12-08T12:00:00Z',
};

List<String> _reads(RootFixture f) => [
  for (final request in f.adapter.calls)
    if (request.method == 'POST' && request.path == '/channels/cb/read')
      '${(request.data as Map)['seq']}',
];

void main() {
  for (final cover in _Cover.values) {
    testWidgets('covering ${cover.name} suppresses main timeline reads', (
      t,
    ) async {
      addTearDown(RaftUserActivity.forget);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final companion = cover != _Cover.profile && cover != _Cover.task;
      final content = companion
          ? NativeContentCoordinator(ownsSystemIntegration: false)
          : null;
      final f = RootFixture(contentOverride: content);
      f.overrides['GET /announcements/active'] = (_) => {'announcements': []};
      f.overrides['GET /servers/b/sidebar-order'] = (_) => {'pinned': []};
      f.overrides['GET /channels/cb/message-display-settings'] = (_) => {
        'collapseLongMessages': true,
      };
      f.overrides['GET /channels/cb/notification-settings'] = (_) => {
        'activityMuted': false,
      };
      f.overrides['GET /messages/channel/cb'] = (_) => {
        'messages': [_message(60)],
        'hasMore': false,
        'hasNewer': false,
      };
      f.overrides['GET /tasks/t1'] = (_) => {
        'id': 't1',
        'channelId': 'cb',
        'title': 'Cover task',
        'status': 'todo',
      };
      await f.mount(
        t,
        'light',
        switch (cover) {
          _Cover.resizedSettings => 1280,
          _Cover.mediumSettings => 850,
          _ => 630,
        },
        uri: Uri.parse(_conversation),
        desktopWindows: companion ? ObjectStartupWindow(_conversation) : null,
      );
      try {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await f.flush(t);
        final w = f.workspace(t);
        expect(w.foreground, isTrue);
        expect(paintedMessage(t, 'read-60'), isNotNull);
        f.adapter.calls.clear();
        RaftUserActivity.forget();

        final start = w.location;
        final details = ChannelDetailsStore.of(w);
        switch (cover) {
          case _Cover.resizedSettings:
          case _Cover.mediumSettings:
            details.open(w.channel!);
          case _Cover.files:
            ChannelSideCards.toggle(w, ChannelSideCard.files);
          case _Cover.tasks:
            ChannelSideCards.toggle(w, ChannelSideCard.tasks);
          case _Cover.profile:
            w.navigation.navigate(start.withQuery({'profile': 'human:bob'}));
            w.notifyListeners();
          case _Cover.task:
            w.navigation.navigate(start.withQuery({'task': 'cb:task:t1'}));
            w.notifyListeners();
        }
        await f.flush(t);
        // The existing Files cache retires entries without disposing them.
        if (cover == _Cover.files) {
          addTearDown(w.channelFilesStore('cb').dispose);
        }

        Future<void> arrive(int seq) async {
          f.client.event('message:new', _message(seq));
          await f.flush(t);
        }

        Future<void> pressKey() async {
          await t.sendKeyEvent(LogicalKeyboardKey.shiftLeft);
          await f.flush(t);
        }

        if (cover == _Cover.resizedSettings) {
          expect(paintedMessage(t, 'read-60'), isNotNull);
          expect(
            find.byKey(const ValueKey('channel-side-overlay')),
            findsNothing,
          );
          await arrive(61);
          await pressKey();
          expect(_reads(f), ['61']);
          t.view.physicalSize = const Size(630, 900);
          await f.flush(t);
          f.adapter.calls.clear();
        }

        final timeline = find.byKey(const ValueKey('chat-list-channel'));
        expect(timeline.hitTestable(), findsNothing);
        if (companion) {
          expect(
            find.byKey(const ValueKey('channel-side-overlay')),
            findsOneWidget,
          );
        }
        final seq = cover == _Cover.resizedSettings ? 62 : 61;
        RaftUserActivity.forget();
        if (companion) {
          expect(w.location.channelPage, isNull);
          await arrive(seq);
          await pressKey();
        }
        // Simulate recent activity without depending on which focus node
        // owns the profile or task page, then deliver a real live message.
        RaftUserActivity.mark();
        await arrive(companion ? seq + 1 : seq);
        expect(timeline.hitTestable(), findsNothing);
        expect(_reads(f), isEmpty);
        expect(w.conversationReads.unread['cb'], companion ? 2 : 1);

        switch (cover) {
          case _Cover.resizedSettings:
          case _Cover.mediumSettings:
            details.close();
          case _Cover.files:
            ChannelSideCards.close(w, ChannelSideCard.files);
          case _Cover.tasks:
            ChannelSideCards.close(w, ChannelSideCard.tasks);
          case _Cover.profile:
          case _Cover.task:
            w.navigation.navigate(start);
            w.notifyListeners();
        }
        await f.flush(t);
        expect(timeline.hitTestable(), findsOneWidget);
        expect(_reads(f), ['${companion ? seq + 1 : seq}']);
        f.adapter.calls.clear();
        RaftUserActivity.mark();
        final latest = companion ? seq + 2 : seq + 1;
        await arrive(latest);
        expect(_reads(f), ['$latest']);
      } finally {
        await f.close(t);
        if (content != null) {
          await content.dockUnread.dispose();
          await f.content.dispose();
          content.notifications.dispose();
        }
      }
    }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
  }
}
