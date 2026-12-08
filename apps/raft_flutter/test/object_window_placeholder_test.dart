// An object window is never blank (W45-09-12): when its conversation or
// thread cannot be shown, at startup or while it is open, it says so in its
// own place and never moves the main window by itself. Web 1.45
// ChannelAccessLost.tsx (the main layout's "You're no longer in this
// channel" / "This conversation isn't available to you"), ChatPanel.tsx:1669
// ChatPanelNoChannel ("Select a channel", no Back in a window).

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/channel_access_loss.dart';
import 'package:raft_flutter/data/raft_location.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/platform/desktop_windows.dart';
import 'package:raft_ui/raft_ui.dart';

import 'chat_object_window_routing_test.dart' show expectPlace;
import 'chat_object_window_test.dart'
    show ChatWindowFixture, mountWorkspace, settle, unmount;
import 'desktop_server_windows_test.dart' show WindowsFixture;
import 'message_presentation_test.dart' show MessageAdapter;
import 'thread_object_window_test.dart'
    show ThreadWindowFixture, mountThreadPage, openSideThread, threadAt;

final _lost = find.text("You're no longer in this channel");
final _noReplies = find.text('No replies yet');

/// A live socket feed for a mounted window ([mountThreadPage] `live`).
StreamController<RaftEvent> _feed() {
  final live = StreamController<RaftEvent>.broadcast(sync: true);
  addTearDown(live.close);
  return live;
}

/// Turns the real event loop and then the fake one, once each, until [done].
/// A live event is handled in this test's fake-async zone (the workspace's
/// socket listener), but an HTTP read it starts finishes its Dio round trip
/// on the real event loop. settle() gives the real loop one 30 ms window and
/// then pumps fake time only while frames are scheduled, so a read still in
/// flight after that window waited for the test's teardown, and the test saw
/// the state from before it. The bound only turns a step that never comes
/// into a failure naming it.
Future<void> _until(WidgetTester t, bool Function() done, String what) async {
  for (var turn = 0; turn < 100 && !done(); turn++) {
    await t.runAsync(() => Future<void>.delayed(Duration.zero));
    await t.pump(Duration.zero);
  }
  expect(done(), isTrue, reason: what);
  await settle(t);
}

/// The server's way of taking c1 away: its member list changed and c1 no
/// longer reads (channel_repository refreshChannel; the server emits no
/// `channel:removed`). Flutter also handles a `channel:removed` event.
/// Returns once [w] has revoked c1.
Future<void> _removeC1(
  WidgetTester t,
  WorkspaceController w,
  StreamController<RaftEvent> live,
  MessageAdapter api, {
  required bool event,
}) async {
  api.routes['GET /channels/c1'] = (_) =>
      (404, {'error': 'Channel not found or not visible'});
  live.add(
    event
        ? const RaftEvent('channel:removed', {'channelId': 'c1'})
        : const RaftEvent('channel:members-updated', {'channelId': 'c1'}),
  );
  await _until(
    t,
    () => w.sessionScope.revokedChannels.contains('c1'),
    'c1 is revoked here',
  );
}

final _unavailable = find.text("This conversation isn't available to you");

void _loseAccess(WorkspaceController w, String channel) =>
    ChannelAccessLoss.of(w.client).noteReadError(
      channel,
      RaftApiException.response(
        'Access denied',
        status: 403,
        body: {'error': 'Access denied'},
      ),
    );

/// [windows] on c1, then at c9, which GET /channels/c9 answers with
/// [status] and [error].
Future<(WorkspaceController, MessageAdapter)> _openUnreadable(
  WidgetTester t,
  DesktopWindows windows, {
  required int status,
  required String error,
  Size size = const Size(1280, 800),
}) async {
  final (w, api) = await mountWorkspace(t, windows, size: size);
  api.routes['GET /channels/c9'] = (_) => (status, {'error': error});
  w.navigation.navigate(RaftLocation.parse('/s/demo/channel/c9'));
  await t.runAsync(() => w.resolveConversationChannel('c9'));
  await settle(t);
  return (w, api);
}

void main() {
  group('a chat window', () {
    testWidgets(
      'that loses its conversation says so; Back to channels shows them in the main window and this window keeps its conversation',
      (t) async {
        final window = ChatWindowFixture('c1', '/s/demo/channel/c1');
        final (w, _) = await mountWorkspace(t, window);
        _loseAccess(w, 'c1');
        await settle(t);
        expect(_lost, findsOneWidget);
        await t.tap(find.text('Back to channels'));
        await settle(t);
        expectPlace(window.main.single, '/s/demo');
        expect(w.location.uri.path, '/s/demo/channel/c1');
        expect(w.channel?.id, 'c1', reason: 'no other channel is opened here');
        expect(_lost, findsOneWidget);
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets(
      'that cannot open its conversation (deleted, or not for this person) says so',
      (t) async {
        final window = ChatWindowFixture('c9', '/s/demo/channel/c9');
        await _openUnreadable(
          t,
          window,
          status: 404,
          error: 'Channel not found or not visible',
        );
        expect(_unavailable, findsOneWidget);
        expect(window.main, isEmpty);
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    for (final size in [const Size(1280, 800), const Size(600, 800)]) {
      testWidgets(
        'that cannot load its conversation says "Select a channel", with no Back (${size.width.toInt()} wide)',
        (t) async {
          final window = ChatWindowFixture('c9', '/s/demo/channel/c9');
          await _openUnreadable(
            t,
            window,
            status: 500,
            error: 'Server error',
            size: size,
          );
          expect(find.text('Select a channel'), findsOneWidget);
          // The narrow page's Back is an arrow button (RaftChannelResolutionBody).
          expect(find.byTooltip('Back'), findsNothing);
          expect(
            find.byWidgetPredicate(
              (w) => w is RaftPanelIconButton && w.glyph == RaftGlyph.arrowLeft,
            ),
            findsNothing,
          );
          expect(window.main, isEmpty);
          await unmount(t);
        },
        variant: TargetPlatformVariant.only(TargetPlatform.linux),
      );
    }

    for (final event in [true, false]) {
      testWidgets(
        'whose conversation is taken away live (${event ? 'channel:removed' : 'members-updated, then 404'}) with its thread open leaves the main window where it is',
        (t) async {
          final live = _feed();
          final window = ChatWindowFixture('c1', '/s/demo/channel/c1');
          final (w, api) = await mountWorkspace(t, window, live: live);
          await t.runAsync(
            () => w.openThreadIdentity(
              parentChannelId: 'c1',
              parentMessageId: 'm1',
            ),
          );
          await settle(t);
          await _removeC1(t, w, live, api, event: event);
          expect(window.main, isEmpty, reason: 'the main window is not moved');
          expect(w.location.uri.path, '/s/demo/channel/c1');
          await unmount(t);
        },
        variant: TargetPlatformVariant.only(TargetPlatform.linux),
      );
    }

    testWidgets('closing its own thread still closes it here', (t) async {
      final window = ChatWindowFixture('c1', '/s/demo/channel/c1');
      final (w, _) = await mountWorkspace(t, window);
      await t.runAsync(
        () =>
            w.openThreadIdentity(parentChannelId: 'c1', parentMessageId: 'm1'),
      );
      await settle(t);
      expect(w.location.thread.toString(), 'c1:m1');
      w.closeThread();
      await settle(t);
      expect(w.location.thread, isNull);
      expect(window.main, isEmpty);
      await unmount(t);
    }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
  });

  group('a thread window', () {
    for (final event in [true, false]) {
      final how = event ? 'channel:removed' : 'members-updated, then 404';
      testWidgets(
        'whose channel is taken away live ($how) says so and leaves the main window where it is',
        (t) async {
          final live = _feed();
          final window = ThreadWindowFixture('c1:m1', threadAt);
          final (w, api) = await mountThreadPage(
            t,
            window,
            at: Uri.parse(threadAt),
            live: live,
          );
          await openSideThread(t, w);
          expect(_unavailable, findsNothing);
          await _removeC1(t, w, live, api, event: event);
          expect(window.main, isEmpty, reason: 'the main window is not moved');
          expect(w.location.thread.toString(), 'c1:m1');
          expect(_unavailable, findsOneWidget);
          expect(_noReplies, findsNothing);
          await unmount(t);
        },
        variant: TargetPlatformVariant.only(TargetPlatform.linux),
      );

      testWidgets(
        'whose channel is taken away live ($how) before its thread opens says so, not "No replies yet"',
        (t) async {
          final live = _feed();
          final window = ThreadWindowFixture('c1:m1', threadAt);
          final (w, api) = await mountThreadPage(
            t,
            window,
            at: Uri.parse(threadAt),
            live: live,
          );
          expect(w.threadIdentity, isNull, reason: 'its thread is not open');
          await _removeC1(t, w, live, api, event: event);
          expect(window.main, isEmpty, reason: 'the main window is not moved');
          expect(w.location.thread.toString(), 'c1:m1');
          expect(_unavailable, findsOneWidget);
          expect(_noReplies, findsNothing);
          await unmount(t);
        },
        variant: TargetPlatformVariant.only(TargetPlatform.linux),
      );
    }

    testWidgets(
      'whose thread is closed under it (its channel removed, access denied) says so and leaves the main window where it is',
      (t) async {
        final window = ThreadWindowFixture('c1:m1', threadAt);
        final (w, _) = await mountThreadPage(
          t,
          window,
          at: Uri.parse(threadAt),
        );
        await openSideThread(t, w);
        expect(_unavailable, findsNothing);
        w.closeThread();
        await settle(t);
        expect(window.main, isEmpty, reason: 'the main window is not moved');
        expect(w.location.thread.toString(), 'c1:m1');
        expect(_unavailable, findsOneWidget);
        expect(find.text('No replies yet'), findsNothing);
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets(
      "whose thread cannot be loaded (its message deleted) says so in the thread",
      (t) async {
        const at = '/s/demo/channel/c1?thread=c1%3Am9';
        final window = ThreadWindowFixture('c1:m9', at);
        final (w, api) = await mountThreadPage(t, window, at: Uri.parse(at));
        api.routes['GET /channels/c1/threads/m9'] = (_) =>
            (404, {'error': 'Message not found'});
        await t.runAsync(
          () => w.openThreadIdentity(
            parentChannelId: 'c1',
            parentMessageId: 'm9',
            navigate: false,
          ),
        );
        await settle(t);
        expect(find.text("Couldn't load this thread"), findsOneWidget);
        expect(window.main, isEmpty);
        await unmount(t);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets('that loses its conversation says so instead of its thread', (
      t,
    ) async {
      final window = ThreadWindowFixture('c1:m1', threadAt);
      final (w, _) = await mountThreadPage(t, window, at: Uri.parse(threadAt));
      await openSideThread(t, w);
      _loseAccess(w, 'c1');
      await settle(t);
      expect(_lost, findsOneWidget);
      await t.tap(find.text('Back to channels'));
      await settle(t);
      expectPlace(window.main.single, '/s/demo');
      expect(w.location.thread.toString(), 'c1:m1');
      expect(w.channel?.id, 'c1', reason: 'no other channel is opened here');
      expect(_lost, findsOneWidget);
      await unmount(t);
    }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
  });

  // An object window shows one server's object. When its own engine learns
  // this account is no longer in that server (the removal, or the
  // reconnect's "Not a member of this server" refusal on its own socket), it
  // closes instead of running the main window's membership recovery, which
  // would move it to another server or show onboarding (review #836 M4b).
  group('no longer in its server (review #836 M4b)', () {
    const signals = [
      RaftEvent('server:membership-removed', {'serverId': 's1'}),
      RaftEvent('connection:error', {'notServerMember': true}),
    ];
    bool readServers(MessageAdapter api) =>
        api.calls.any((c) => c.method == 'GET' && c.path == '/servers');

    for (final signal in signals) {
      for (final thread in [false, true]) {
        final kind = thread ? 'a thread window' : 'a chat window';
        testWidgets(
          '$kind closes itself on ${signal.name}, without recovering membership',
          (t) async {
            final live = _feed();
            final window = thread
                ? ThreadWindowFixture('c1:m1', threadAt)
                : ChatWindowFixture('c1', '/s/demo/channel/c1');
            final (w, api) = thread
                ? await mountThreadPage(
                    t,
                    window,
                    at: Uri.parse(threadAt),
                    live: live,
                  )
                : await mountWorkspace(t, window, live: live);
            api.routes['GET /servers'] = (_) => [
              {'id': 's2', 'slug': 'other', 'name': 'Other', 'role': 'owner'},
            ];
            live.add(signal);
            await settle(t);
            expect(window.closes, 1);
            // The recovery revokes the server first, at once.
            expect(w.sessionScope.revokedServers, isEmpty);
            expect(readServers(api), isFalse, reason: 'no membership recovery');
            expect(w.server?.id, 's1', reason: 'it never moves to another');
            expect(window.main, isEmpty);
            await unmount(t);
          },
          variant: TargetPlatformVariant.only(TargetPlatform.linux),
        );
      }

      testWidgets(
        'the main window recovers its membership on ${signal.name}, as before',
        (t) async {
          final live = _feed();
          final (_, api) = await mountWorkspace(
            t,
            WindowsFixture(),
            live: live,
          );
          api.routes['GET /servers'] = (_) => [
            {'id': 's2', 'slug': 'other', 'name': 'Other', 'role': 'owner'},
          ];
          live.add(signal);
          await _until(t, () => readServers(api), 'the server list is read');
          await unmount(t);
        },
        variant: TargetPlatformVariant.only(TargetPlatform.linux),
      );
    }
  });
}
