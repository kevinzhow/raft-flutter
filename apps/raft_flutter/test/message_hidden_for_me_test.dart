import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/activity_inbox_row.dart';
import 'package:raft_flutter/features/chat_view.dart';
import 'package:raft_ui/raft_ui.dart';

import 'message_presentation_test.dart' show fixture;
import 'support/activity_row_harness.dart';

/// Delete for me (#proj-chat:#65, server #18123): a message this reader hid
/// that still has thread replies keeps its place as the server's placeholder,
/// `{id, channelId, seq, threadId, createdAt, hiddenForMe: true, content: ""}`
/// (packages/server/src/services/personalMessageVisibility.ts). It carries no
/// sender at all, so a row that reads it as an ordinary message shows an empty
/// body signed "System" with an avatar.
///
/// Web draws one muted line with no avatar and no name (MessageItem
/// `hiddenForMe`, `HIDDEN_ROW_GROUP_DEFAULTS`), and its Activity row says the
/// same thing in place of the root's words (InboxRow `parentHiddenForMe`).
void main() {
  Map<String, dynamic> row(String id, int minute) => {
    'id': id,
    'channelId': 'c1',
    'seq': minute + 1,
    'senderId': 'carol',
    'senderType': 'user',
    'senderName': 'Carol',
    'createdAt': DateTime.utc(2026, 11, 1, 9, minute).toIso8601String(),
    'content': 'Body $id',
    'reactions': [
      {
        'emoji': '👍',
        'count': 1,
        'reactorIds': ['bob'],
        'reactorNames': ['Bob'],
      },
    ],
  };

  /// The server's placeholder, with every field it sends and nothing else.
  Map<String, dynamic> hiddenRoot(String id, int minute) => {
    'id': id,
    'channelId': 'c1',
    'seq': minute + 1,
    'threadId': null,
    'createdAt': DateTime.utc(2026, 11, 1, 9, minute).toIso8601String(),
    'hiddenForMe': true,
    'content': '',
  };

  test('the placeholder is a hidden row, an ordinary message is not', () {
    expect(RaftMessage(hiddenRoot('m1', 0)).hiddenForMe, isTrue);
    expect(RaftMessage(row('m1', 0)).hiddenForMe, isFalse);
    // An older server never sends the field, and its rows keep their body.
    expect(RaftMessage(const {'id': 'm1'}).hiddenForMe, isFalse);
  });

  testWidgets(
    'a hidden thread root is one muted line, not an empty System row',
    (t) async {
      final (w, transport) = (await t.runAsync(() => fixture('member')))!;
      addTearDown(w.dispose);
      w.messageDomain.ledger.switchServer('s1');
      w.messageDomain.ledger.ingest([
        row('m1', 0),
        hiddenRoot('m2', 1),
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

      expect(find.text('Body m1'), findsOneWidget);
      final notice = find.text('You deleted this message (only for you)');
      expect(notice, findsOneWidget);
      // No sender came with the placeholder, so nothing may be invented for it.
      expect(find.text('System'), findsNothing);
      final tile = t.widget<RaftMessageTile>(
        find.ancestor(of: notice, matching: find.byType(RaftMessageTile)),
      );
      // Web: showAvatar false, showName false, not actionable.
      expect(tile.author, isEmpty);
      expect(tile.headerless, isTrue);
      expect(tile.hoverToolbar, isNull);
      expect(tile.reactions, isEmpty);
      // The message above it keeps its own header.
      final above = t.widget<RaftMessageTile>(
        find.ancestor(
          of: find.text('Body m1'),
          matching: find.byType(RaftMessageTile),
        ),
      );
      expect(above.headerless, isFalse);
      expect(find.text('Carol'), findsOneWidget);
    },
  );

  testWidgets('an Activity row for a thread whose root I hid says so', (
    t,
  ) async {
    final f = RowFixture(channels: [channelRecord('c1', 'launch-week')]);
    addTearDown(f.dispose);
    useFixedClock();
    await pumpRowApp(
      t,
      ActivityInboxRow(
        row: threadRow(
          // What the followed-thread list sends for it (server
          // channelService.ts: `hiddenForMe: true` and an empty root preview).
          parentPreview: '',
          extra: const {'hiddenForMe': true},
        ),
        host: f.host(filter: 'all'),
      ),
    );
    final title = find.byKey(const ValueKey('conversation-card-primary'));
    expect(
      t.widget<Text>(title).data,
      'You deleted this message (only for you)',
    );
    expect(
      t.widget<Text>(title).style!.color,
      RaftTokens.of(t.element(title)).colors['foreground-placeholder'],
    );
  });

  testWidgets('a hide that lands on a loaded message leaves nothing of it', (
    t,
  ) async {
    final (w, transport) = (await t.runAsync(() => fixture('member')))!;
    addTearDown(w.dispose);
    w.messageDomain.ledger.switchServer('s1');
    final generation = w.messageDomain.ledger.generation;
    // Loaded with everything a row can carry about its sender and context,
    // and followed by another message from the same author.
    w.messageDomain.ledger.ingest([
      {
        ...row('m1', 0),
        'senderType': 'agent',
        'delegatedBy': const {
          'id': 'a9',
          'name': 'friday',
          'displayName': 'Friday',
          'avatarUrl': null,
          'deleted': false,
        },
        'commentRef': const {'filename': 'secret.pdf', 'attachmentId': 'a1'},
      },
      {...row('m2', 1), 'senderType': 'agent'},
    ], expectedGeneration: generation);
    // The server's placeholder replaces the row: a reload would bring exactly
    // this, with no sender, delegation, comment reference or words to keep.
    w.messageDomain.ledger.ingestUpdate(
      hiddenRoot('m1', 0),
      expectedGeneration: generation,
    );
    final stored = w.messageDomain.ledger
        .messages('c1')
        .firstWhere((m) => m['id'] == 'm1');
    expect(stored['senderId'], isNull);
    expect(stored['delegatedBy'], isNull);
    expect(stored['commentRef'], isNull);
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
    expect(
      find.text('You deleted this message (only for you)'),
      findsOneWidget,
    );
    expect(find.text('Body m1'), findsNothing);
    expect(find.textContaining('Friday'), findsNothing);
    expect(find.textContaining('secret.pdf'), findsNothing);
    // The next message from the same author opens its own group: the hidden
    // row above it has no sender to continue.
    expect(find.text('Body m2'), findsOneWidget);
    expect(find.text('Carol'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a thread whose root I hid opens on that one line', (t) async {
    final (w, transport) = (await t.runAsync(() => fixture('member')))!;
    addTearDown(w.dispose);
    w.messageDomain.ledger.switchServer('s1');
    w.messageDomain.ledger.ingest([
      {...hiddenRoot('root', 0), 'threadId': null},
      {...row('reply', 1), 'channelId': 't1', 'threadId': 'root'},
    ], expectedGeneration: w.messageDomain.ledger.generation);
    w.messageDomain.visibleIds['t1'] = {'reply'};
    w.messageDomain.state.threadParent = RaftMessage(hiddenRoot('root', 0));
    w.threadChannelId = 't1';
    transport.routes['GET /agents'] = (_) => [];
    transport.routes['GET /servers/s1/members'] = (_) => [];
    transport.routes['GET /tasks'] = (_) => [];
    t.view.physicalSize = const Size(1200, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(body: RaftChatView(controller: w, thread: true)),
      ),
    );
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await t.pumpAndSettle();
    // The replies are why the root is still there at all (#proj-chat:#65).
    expect(find.text('Body reply'), findsOneWidget);
    expect(
      find.text('You deleted this message (only for you)'),
      findsOneWidget,
    );
    expect(find.text('System'), findsNothing);
    await t.pumpWidget(const SizedBox());
  });
}
