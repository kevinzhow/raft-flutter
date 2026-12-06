import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/resource_view.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_ui/test_themes.dart';

Map<String, dynamic> thread({bool following = true, int unread = 3}) => {
  'kind': 'thread',
  'threadChannelId': 'thread',
  'parentChannelId': 'channel',
  'parentChannelName': 'General',
  'parentMessageId': 'parent',
  'parentContent': 'Retained parent',
  'parentSenderName': 'Alice',
  'parentSenderType': 'user',
  'parentSenderId': 'alice',
  'latestActivityMessageId': 'reply',
  'latestActivitySeq': '10',
  'latestActivityPreview': 'Retained reply',
  'latestActivitySenderType': 'user',
  'latestActivitySenderId': 'alice',
  'latestActivitySenderName': 'Alice',
  'lastReplyAt': '2026-10-10T01:00:00Z',
  'replyCount': 2,
  'unreadCount': unread,
  'firstUnreadMessageId': unread > 0 ? 'reply' : null,
  'hasMention': unread > 0,
  'isFollowing': following,
};

class Client extends RaftClient {
  Client()
    : super(origin: 'https://fixture.test', sessionStore: MemorySessionStore());
  final posts = <({String path, dynamic data})>[];
  final pending = <Completer<dynamic>>[];
  @override
  Future<dynamic> request(
    String method,
    String path, {
    dynamic data,
    Map<String, dynamic>? query,
    bool authorized = true,
    bool retried = false,
    UploadCancellation? cancellation,
    void Function(int, int)? onSendProgress,
    Map<String, dynamic>? headers,
    bool acceptServerExit = false,
    Duration? receiveTimeout,
  }) {
    // The rollout flags are read once the page is up; they are not under test.
    if (path == '/feature-flags/evaluate') {
      return Future.value({'evaluations': []});
    }
    // The saved-badge read every window makes (SavedCountStore): not under test.
    if (path == '/channels/saved/check') {
      return Future.value(<String, dynamic>{});
    }
    posts.add((path: path, data: data));
    final response = Completer<dynamic>();
    pending.add(response);
    return response.future;
  }
}

class Workspace extends WorkspaceController {
  Workspace(super.client);
  Map<String, dynamic> row = thread();
  Completer<dynamic>? inbox;
  int inboxRequests = 0;
  @override
  Future<void> refreshUnread() async {}
  @override
  Future<dynamic> query(String path, {Map<String, dynamic>? query}) async {
    if (path == '/agents' || path.endsWith('/members')) return [];
    inboxRequests++;
    return inbox?.future ??
        {
          'items': [Map<String, dynamic>.of(row)],
          'totalCount': 1,
          'totalUnreadCount': row['unreadCount'],
          'hasMore': false,
        };
  }
}

void main() {
  for (final dark in raftThemeMatrix([false, true])) {
    late Client client;
    late Workspace workspace;
    final acceptedWindows = <Map?>[];
    setUp(() {
      acceptedWindows.clear();
      client = Client()..user = RaftRecord({'id': 'alice'});
      client.selectServer('s');
      workspace = Workspace(client)
        ..server = RaftRecord({'id': 's', 'role': 'owner'})
        ..channels = [
          RaftChannel({'id': 'channel', 'name': 'General', 'joined': true}),
        ];
    });
    tearDown(() async {
      workspace.dispose();
      await client.dispose();
    });
    Future<dynamic> mount(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: raftTheme(dark: dark),
          home: Scaffold(
            body: ResourceView(
              controller: workspace,
              section: 'activity',
              onMessage: (_, _) async {},
              onActivityWindowAccepted: (
                window, {
                firstPage = false,
                local = false,
              }) => acceptedWindows.add(window),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return tester.state(find.byType(ResourceView));
    }

    /// Web hides an unfollowed thread from the list it was unfollowed in; the
    /// next visit lists it again, marked unfollowed, with Follow.
    Future<dynamic> revisit(WidgetTester tester) async {
      workspace.row = thread(following: false, unread: 0);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      return mount(tester);
    }

    Future<void> action(WidgetTester tester, String label) async {
      await tester.tap(
        find.byType(RaftInboxItem),
        buttons: kSecondaryMouseButton,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(RaftMenuButtonItem, label));
      await tester.pumpAndSettle();
    }

    testWidgets(
      '[N24g] ${dark ? 'dark' : 'light'} Unfollow ACK fences a held prior read and overlays a later stale read until convergence',
      (tester) async {
        final dynamic state = await mount(tester);
        await action(tester, 'Unfollow');
        final held = Completer<dynamic>();
        workspace.inbox = held;
        final Future<void> oldRead = state.load();
        await tester.pump();
        // Unfollow takes the row out of the list at once (Web).
        expect(find.byType(RaftInboxItem), findsNothing);
        client.pending.single.complete({});
        await tester.pumpAndSettle();
        expect((state.rows.single as Map)['isFollowing'], false);
        held.complete({
          'items': [thread()],
          'totalUnreadCount': 3,
          'hasMore': false,
        });
        await oldRead;
        await tester.pumpAndSettle();
        expect((state.rows.single as Map)['isFollowing'], false);
        expect(state.totalUnreadCount, 0);
        workspace.inbox = null;
        await state.load();
        await tester.pumpAndSettle();
        expect((state.rows.single as Map)['isFollowing'], false);
        expect((state.rows.single as Map)['unreadCount'], 0);
        workspace.row = thread(following: false, unread: 0);
        await state.load();
        await tester.pumpAndSettle();
        // A later authoritative refollow is accepted after convergence.
        workspace.row = thread(following: true, unread: 0);
        await state.load();
        await tester.pumpAndSettle();
        expect((state.rows.single as Map)['isFollowing'], true);
      },
    );
    testWidgets(
      '[N24g] ${dark ? 'dark' : 'light'} Follow ACK exposes Unfollow without resurrecting cleared unread from a stale response',
      (tester) async {
        dynamic state = await mount(tester);
        await action(tester, 'Unfollow');
        client.pending[0].complete({});
        await tester.pumpAndSettle();
        state = await revisit(tester);
        await action(tester, 'Follow');
        expect(client.posts[1].path, '/channels/threads/follow');
        expect(client.posts[1].data, {'parentMessageId': 'parent'});
        client.pending[1].complete({});
        await tester.pumpAndSettle();
        expect((state.rows.single as Map)['isFollowing'], true);
        expect((state.rows.single as Map)['unreadCount'], 0);
        // A stale answer (still unfollowed) does not undo the acknowledged Follow.
        // (The cleared-unread fence belongs to the Unfollow in the same visit;
        // Web hides an unfollowed row, so that pair cannot happen in one visit.)
        workspace.row = thread(following: false);
        await state.load();
        await tester.pumpAndSettle();
        expect((state.rows.single as Map)['isFollowing'], true);
        await tester.tap(
          find.byType(RaftInboxItem),
          buttons: kSecondaryMouseButton,
        );
        await tester.pumpAndSettle();
        expect(
          find.widgetWithText(RaftMenuButtonItem, 'Unfollow'),
          findsOneWidget,
        );
      },
    );
    testWidgets(
      '[N24g] ${dark ? 'dark' : 'light'} failed Unfollow preserves canonical state and reconciles instead of accepting success',
      (tester) async {
        final dynamic state = await mount(tester);
        await action(tester, 'Unfollow');
        client.pending.single.completeError(
          const RaftApiException('Failed', status: 500),
        );
        await tester.pumpAndSettle();
        expect((state.rows.single as Map)['isFollowing'], true);
        expect((state.rows.single as Map)['unreadCount'], 3);
        expect(workspace.inboxRequests, 2);
      },
    );
    testWidgets(
      '[N24g] ${dark ? 'dark' : 'light'} principal change retires late ACK and the old menu handler',
      (tester) async {
        final dynamic state = await mount(tester);
        await tester.tap(
          find.byType(RaftInboxItem),
          buttons: kSecondaryMouseButton,
        );
        await tester.pumpAndSettle();
        final oldHandler = tester
            .widget<RaftMenuButtonItem>(
              find.widgetWithText(RaftMenuButtonItem, 'Unfollow'),
            )
            .onPressed;
        await tester.tap(find.widgetWithText(RaftMenuButtonItem, 'Unfollow'));
        await tester.pumpAndSettle();
        client.user = RaftRecord({'id': 'bob'});
        workspace.notifyListeners();
        await tester.pumpAndSettle();
        client.pending.single.complete({});
        await tester.pumpAndSettle();
        expect((state.rows.single as Map)['isFollowing'], true);
        expect((state.rows.single as Map)['unreadCount'], 3);
        oldHandler!();
        await tester.pumpAndSettle();
        expect(client.posts, hasLength(1));
      },
    );
    testWidgets(
      '[N24g] ${dark ? 'dark' : 'light'} denied Unfollow retires accepted Activity rows',
      (tester) async {
        final dynamic state = await mount(tester);
        await action(tester, 'Unfollow');
        client.pending.single.completeError(
          const RaftApiException('Denied', status: 403),
        );
        await tester.pumpAndSettle();
        expect(state.rows, isEmpty);
        expect(find.byType(RaftInboxItem), findsNothing);
        // Web: the list is empty and the load failed: its banner, not the cause.
        expect(find.byKey(const ValueKey('inbox-load-failed')), findsOneWidget);
      },
    );
    testWidgets(
      '[N24g] ${dark ? 'dark' : 'light'} Unfollow ACK retains row and exposes Follow before stale inbox read',
      (tester) async {
        final dynamic state = await mount(tester);
        await action(tester, 'Unfollow');
        expect(client.posts.single.path, '/channels/threads/unfollow');
        expect(
          (state.rows.single as Map)['isFollowing'],
          true,
          reason: 'No success before POST acknowledgement.',
        );
        client.pending.single.complete({});
        await tester.pumpAndSettle();
        expect((state.rows.single as Map)['isFollowing'], false);
        expect((state.rows.single as Map)['unreadCount'], 0);
        expect(state.totalUnreadCount, 0);
        expect(acceptedWindows.last?['totalUnreadCount'], 0);
        expect(
          ((acceptedWindows.last?['items'] as List).single
              as Map)['isFollowing'],
          false,
        );
        expect(
          workspace.inboxRequests,
          1,
          reason: 'Source success preserves the acknowledged row without an immediate stale reload.',
        );
        await revisit(tester);
        await tester.tap(
          find.byType(RaftInboxItem),
          buttons: kSecondaryMouseButton,
        );
        await tester.pumpAndSettle();
        expect(
          find.widgetWithText(RaftMenuButtonItem, 'Follow'),
          findsOneWidget,
        );
        expect(
          find.widgetWithText(RaftMenuButtonItem, 'Unfollow'),
          findsNothing,
        );
      },
    );
  }
}
