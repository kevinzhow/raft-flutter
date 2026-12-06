import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/resource_view.dart';
import 'package:raft_ui/raft_ui.dart';

import 'activity_incremental_refresh_test.dart'
    show ActivityClient, ActivityWorkspace, activityFixture, activityScroll;
import 'activity_new_updates_test.dart' show readableRow;

void main() {
  late ActivityClient client;
  late ActivityWorkspace workspace;
  setUp(() async {
    (client, workspace) = activityFixture();
    workspace.inbox = [for (final row in workspace.inbox) readableRow(row)];
    // The workspace's Activity store of a signed-in session judges whether a
    // live message is unread; under task #396 only that moves a row.
    await client.login('fixture', 'fixture');
    client.selectServer('s1');
    workspace.activityUnread;
  });

  testWidgets('a live Activity update preserves a held bottom bounce', (
    tester,
  ) async {
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      workspace.dispose();
      await client.dispose();
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme().copyWith(platform: TargetPlatform.macOS),
        home: Scaffold(
          body: ResourceView(
            controller: workspace,
            section: 'activity',
            onMessage: (_, _) async {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final dynamic page = tester.state(find.byType(ResourceView));
    final scroll = activityScroll(tester);
    expect(page.rows, hasLength(50));
    scroll.position.jumpTo(scroll.position.maxScrollExtent - 20);
    await tester.pumpAndSettle();
    // Nearing the first page's end accepts the automatic next page. Reach the
    // bottom of that loaded window before beginning the held bounce.
    expect(workspace.inboxQueries.map((query) => query['offset']), [0, 50]);
    expect(page.rows, hasLength(60));
    expect(page.hasMore, isFalse);
    scroll.position.jumpTo(scroll.position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(
      scroll.position.pixels,
      closeTo(scroll.position.maxScrollExtent, .01),
    );
    expect(scroll.position.outOfRange, isFalse);
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(CustomScrollView).last),
    );
    try {
      await gesture.moveBy(const Offset(0, -100));
      await gesture.moveBy(const Offset(0, -40));
      await tester.pump();
      expect(scroll.position.outOfRange, isTrue);
      final before = scroll.position.pixels;
      client.emit('message:new', {
        'id': 'bounce-update',
        'channelId': 'ch5',
        'seq': 2000,
        'content': 'Live update while the reader holds the bottom edge',
        'senderId': 'carol',
        'senderType': 'user',
        'senderName': 'Carol',
        'createdAt': '2026-10-10T01:00:00Z',
      });
      await tester.pump();
      expect(page.rows.first['channelId'], 'ch5');
      expect(scroll.position.pixels, closeTo(before, .01));
      expect(scroll.position.outOfRange, isTrue);
      // The move waits for the finger (task #396).
      expect(find.byType(RaftNewUpdatesButton), findsNothing);
    } finally {
      await gesture.up();
      await tester.pumpAndSettle();
    }
    expect(scroll.position.outOfRange, isFalse);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.byType(RaftNewUpdatesButton), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
