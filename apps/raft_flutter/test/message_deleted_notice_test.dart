import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/chat_view.dart';
import 'package:raft_flutter/features/delegated_message.dart';
import 'package:raft_ui/raft_ui.dart';

import 'message_presentation_test.dart' show fixture;

/// Who deleted a message decides its one line (Web messageMutation.ts
/// `deletedByOf` / `formatDeletedNotice`, design 2c). Server 1.63 reuses
/// `deletedAt` for an author deleting their own message (#proj-chat:#55) and
/// says which with `deletedBy`; before it, `deletedAt` only ever meant RFC
/// 077's retraction of a message an assistant sent for its owner.
void main() {
  Map<String, dynamic> row(
    String id,
    int minute, {
    String senderId = 'carol',
    String senderName = 'Carol',
    String? deletedAt = '2026-11-01T10:00:00Z',
    String? deletedBy,
    Map<String, dynamic>? delegatedBy,
  }) => {
    'id': id,
    'channelId': 'c1',
    'seq': minute + 1,
    'senderId': senderId,
    'senderType': 'user',
    'senderName': senderName,
    'createdAt': DateTime.utc(2026, 11, 1, 9, minute).toIso8601String(),
    'content': 'Body $id',
    'deletedAt': deletedAt,
    'deletedBy': deletedBy,
    'delegatedBy': delegatedBy,
  };

  Future<BuildContext> contextOf(WidgetTester t) async {
    late BuildContext context;
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
      ),
    );
    return context;
  }

  String notice(BuildContext c, Map<String, dynamic> message) =>
      messageDeletedNotice(
        c,
        RaftMessage(message),
        senderName: '${message['senderName']}',
        viewerId: 'alice',
      );

  testWidgets(
    'an author deleting their own message is worded by who they are',
    (t) async {
      final c = await contextOf(t);
      expect(
        notice(c, row('m1', 0, deletedBy: 'author')),
        'Carol deleted a message',
      );
      expect(
        notice(
          c,
          row(
            'm2',
            1,
            senderId: 'alice',
            senderName: 'Alice',
            deletedBy: 'author',
          ),
        ),
        'You deleted this message',
      );
    },
  );

  testWidgets('an owner retracting what their assistant sent keeps its line', (
    t,
  ) async {
    final c = await contextOf(t);
    expect(
      notice(
        c,
        row(
          'm1',
          0,
          senderId: 'alice',
          senderName: 'Alice',
          deletedBy: 'owner',
          delegatedBy: const {
            'id': 'a9',
            'name': 'friday',
            'displayName': 'Friday',
            'avatarUrl': null,
            'deleted': false,
          },
        ),
      ),
      'This message was retracted.',
    );
  });

  testWidgets('a server that sends no deletedBy has only retractions', (
    t,
  ) async {
    final c = await contextOf(t);
    // Web gates the author wording on message_edit_delete_v0 instead; a server
    // without the feature sets deletedAt for RFC 077 alone.
    expect(notice(c, row('m1', 0)), 'This message was retracted.');
    // A message that was never deleted has no line at all.
    expect(
      RaftMessage(row('m2', 1, deletedAt: null)).deletedPlaceholder,
      isFalse,
    );
  });

  testWidgets('a message I hid says so even where it was deleted too', (
    t,
  ) async {
    final c = await contextOf(t);
    // Web MessageItem: `deletedNotice = hiddenForMe ? forMeOnly : ...`. The
    // reader's own hide is the nearer fact, and the only one their line is
    // about; a server may well send both (they hid it, its author deleted it).
    expect(
      notice(c, {
        ...row('m1', 0, deletedBy: 'author'),
        'hiddenForMe': true,
      }),
      'You deleted this message (only for you)',
    );
  });

  testWidgets(
    'the timeline says who deleted a message, not that it was retracted',
    (t) async {
      final (w, transport) = (await t.runAsync(() => fixture('member')))!;
      addTearDown(w.dispose);
      w.messageDomain.ledger.switchServer('s1');
      w.messageDomain.ledger.ingest([
        row('m1', 0, deletedBy: 'author'),
        row(
          'm2',
          1,
          senderId: 'alice',
          senderName: 'Alice',
          deletedBy: 'author',
        ),
      ], expectedGeneration: w.messageDomain.ledger.generation);
      w.messageDomain.visibleIds['c1'] = {'m1', 'm2'};
      transport.routes['GET /agents'] = (_) => [];
      transport.routes['GET /servers/s1/members'] = (_) => [];
      transport.routes['GET /tasks'] = (_) => [];
      t.view.physicalSize = const Size(1200, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Scaffold(body: RaftChatView(controller: w)),
        ),
      );
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await t.pumpAndSettle();

      expect(find.text('Carol deleted a message'), findsOneWidget);
      expect(find.text('You deleted this message'), findsOneWidget);
      expect(find.text('This message was retracted.'), findsNothing);
      // Both rows keep their sender and time, and stay out of reach.
      expect(find.text('Carol'), findsOneWidget);
      final deleted = t.widget<RaftMessageTile>(
        find.ancestor(
          of: find.text('Carol deleted a message'),
          matching: find.byType(RaftMessageTile),
        ),
      );
      expect(deleted.hoverToolbar, isNull);
    },
  );
}
