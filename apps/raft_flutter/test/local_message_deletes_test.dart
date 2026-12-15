import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/local_message_deletes.dart';
import 'package:raft_flutter/data/message_hidden_for_me.dart';
import 'package:raft_flutter/data/message_mutation_apply.dart';
import 'package:raft_flutter/data/thread_window_snapshot.dart';
import 'package:raft_flutter/data/workspace_message_windows.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/chat_view.dart';
import 'package:raft_ui/raft_ui.dart';

import 'message_presentation_test.dart' show fixture;
import 'support/history_automatic_fixture.dart';

/// What this device shows of a delete before and after the server has it
/// (#proj-chat:#55 and #65). Web: components/message/localMessageDeletes.ts,
/// messageHiddenForMe.ts and messageDeleteUndo.ts `send`.
void main() {
  Map<String, dynamic> row(
    String id,
    int minute, {
    String channelId = 'c1',
    String senderId = 'alice',
    String senderName = 'Alice',
  }) => {
    'id': id,
    'channelId': channelId,
    'seq': minute + 1,
    'senderId': senderId,
    'senderType': 'user',
    'senderName': senderName,
    'createdAt': DateTime.utc(2026, 11, 1, 9, minute).toIso8601String(),
    'content': 'Body $id',
  };
  final at = DateTime.utc(2026, 11, 1, 10);

  Future<WorkspaceController> loaded(WidgetTester t) async {
    final (w, _) = (await t.runAsync(() => fixture('member')))!;
    addTearDown(w.dispose);
    final ledger = w.messageDomain.ledger..switchServer('s1');
    ledger.ingest([
      row('m1', 0),
      row('m2', 1, senderId: 'carol', senderName: 'Carol'),
      row('m3', 2),
    ], expectedGeneration: ledger.generation);
    w.messageDomain.visibleIds['c1'] = {'m1', 'm2', 'm3'};
    return w;
  }

  List<RaftMessage> shown(WorkspaceController w, {bool thread = false}) {
    w.notifyListeners();
    return w.messageDomain.timeline(thread: thread);
  }

  RaftMessage? shownRow(WorkspaceController w, String id) =>
      shown(w).where((m) => m.id == id).firstOrNull;

  testWidgets('the same list comes back when no delete applies', (t) async {
    final w = await loaded(t);
    final rows = w.messageDomain.messages;
    final deletes = LocalMessageDeletes.of(w.messageDomain.ledger);
    expect(identical(deletes.apply(rows), rows), isTrue);
    // Deletes of messages this list doesn't hold change nothing either (Web
    // `applyLocalMessageDeletes`: "the same array back when nothing applies").
    deletes
      ..deleteForEveryone(RaftMessage(row('elsewhere', 9)), at)
      ..hide('gone', 'c9', keepsReplies: false);
    expect(identical(deletes.apply(rows), rows), isTrue);
  });

  testWidgets('a waiting delete reads as deleted by its author', (t) async {
    final w = await loaded(t);
    final before = shownRow(w, 'm1')!;
    deleteForEveryoneLocally(w.messageDomain, before, at);
    final row = shownRow(w, 'm1')!;
    expect(row.retracted, isTrue);
    expect(row.deletedAt, at);
    // PR #952 words the notice from `deletedBy` alone: without it the line
    // says "This message was retracted.".
    expect(row.deletedBy, MessageDeletedBy.author);
    // Nothing reaches the store: Undo must find the message as it was.
    expect(w.messageDomain.ledger.message('c1', 'm1')?['deletedAt'], isNull);
  });

  testWidgets('the timeline draws "You deleted this message" at once', (
    t,
  ) async {
    final (w, transport) = (await t.runAsync(() => fixture('member')))!;
    addTearDown(w.dispose);
    final ledger = w.messageDomain.ledger..switchServer('s1');
    ledger.ingest([row('m1', 0)], expectedGeneration: ledger.generation);
    w.messageDomain.visibleIds['c1'] = {'m1'};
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

    deleteForEveryoneLocally(
      w.messageDomain,
      RaftMessage(ledger.message('c1', 'm1')!),
      at,
    );
    await t.pump();
    expect(find.text('You deleted this message'), findsOneWidget);
    expect(find.text('This message was retracted.'), findsNothing);
    expect(find.text('Body m1'), findsNothing);

    // Undo: the message is back as it was.
    restoreLocalDelete(w.messageDomain, 'm1');
    await t.pump();
    expect(find.text('Body m1'), findsOneWidget);
    expect(find.text('You deleted this message'), findsNothing);
  });

  testWidgets('Undo brings back the very row, with no deletedAt left', (
    t,
  ) async {
    final w = await loaded(t);
    final before = shownRow(w, 'm1')!;
    deleteForEveryoneLocally(w.messageDomain, before, at);
    expect(shownRow(w, 'm1')!.retracted, isTrue);
    restoreLocalDelete(w.messageDomain, 'm1');
    final after = shownRow(w, 'm1')!;
    expect(identical(after, before), isTrue);
    expect(after.json.containsKey('deletedAt'), isFalse);
    expect(after.json.containsKey('deletedBy'), isFalse);

    // The same for Delete for me: the row returns to its place.
    hideForMeLocally(w.messageDomain, before);
    expect(shownRow(w, 'm1'), isNull);
    restoreLocalDelete(w.messageDomain, 'm1');
    expect(identical(shownRow(w, 'm1'), before), isTrue);
    expect(shown(w).map((m) => m.id), ['m1', 'm2', 'm3']);
  });

  testWidgets('a message hidden for me leaves the list at once', (t) async {
    final w = await loaded(t);
    hideForMeLocally(w.messageDomain, shownRow(w, 'm2')!);
    expect(shown(w).map((m) => m.id), ['m1', 'm3']);
    // The store keeps it until the server answers.
    expect(w.messageDomain.ledger.message('c1', 'm2'), isNotNull);
  });

  testWidgets('a hidden reply leaves its thread', (t) async {
    final w = await loaded(t);
    final ledger = w.messageDomain.ledger;
    ledger.ingest([
      row('r1', 3, channelId: 'th1'),
      row('r2', 4, channelId: 'th1', senderId: 'carol'),
    ], expectedGeneration: ledger.generation);
    w.messageDomain.visibleIds['th1'] = {'r1', 'r2'};
    w.messageDomain.state.threadChannelId = 'th1';
    expect(shown(w, thread: true).map((m) => m.id), ['r1', 'r2']);
    hideForMeLocally(
      w.messageDomain,
      RaftMessage(ledger.message('th1', 'r2')!),
    );
    expect(shown(w, thread: true).map((m) => m.id), ['r1']);
  });

  testWidgets('a hidden root with replies becomes the server placeholder', (
    t,
  ) async {
    final w = await loaded(t);
    final ledger = w.messageDomain.ledger;
    ledger.ingest([
      {...row('m2', 1, senderId: 'carol'), 'threadId': 'th2'},
    ], expectedGeneration: ledger.generation);
    w.messageDomain.summariesByChannel['c1'] = {
      'm2': {'threadChannelId': 'th2', 'replyCount': 3},
    };
    hideForMeLocally(w.messageDomain, RaftMessage(ledger.message('c1', 'm2')!));
    final rows = shown(w);
    expect(rows.map((m) => m.id), ['m1', 'm2', 'm3']);
    final root = rows[1];
    // What a reload would bring (personalTimelineWireRows): its place, time
    // and thread, and no words or sender.
    expect(root.hiddenForMe, isTrue);
    expect(root.content, '');
    expect(root.json['senderId'], isNull);
    expect(root.json['senderName'], isNull);
    expect(root.json['seq'], 2);
    expect(root.json['threadId'], 'th2');
    expect(root.json['createdAt'], row('m2', 1)['createdAt']);
  });

  testWidgets('the open thread parent shows a waiting delete as well', (
    t,
  ) async {
    final w = await loaded(t);
    final parent = RaftMessage({...row('m1', 0), 'threadId': 'th1'});
    w.messageDomain.state.threadParent = parent;
    deleteForEveryoneLocally(w.messageDomain, parent, at);
    expect(w.messageDomain.presentedThreadParent?.retracted, isTrue);
    expect(
      w.messageDomain.presentedThreadParent?.deletedBy,
      MessageDeletedBy.author,
    );
    restoreLocalDelete(w.messageDomain, 'm1');
    expect(identical(w.messageDomain.presentedThreadParent, parent), isTrue);
    // A panel is a direct reader: a hidden root stays as its placeholder.
    hideForMeLocally(w.messageDomain, parent);
    expect(w.messageDomain.presentedThreadParent?.hiddenForMe, isTrue);
    expect(w.messageDomain.presentedThreadParent?.json['threadId'], 'th1');
  });

  testWidgets('a live update during the wait leaves drawn rows as they are', (
    t,
  ) async {
    final w = await loaded(t);
    deleteForEveryoneLocally(w.messageDomain, shownRow(w, 'm1')!, at);
    final drawn = shown(w);
    bool deliver(Map<String, dynamic> payload) => w
        .messageDomain
        .session
        .messages
        .consumeMessageEvent(RaftEvent('message:updated', payload));

    // Another row changes: the deleted one keeps its very object.
    expect(deliver({...row('m3', 2), 'content': 'Edited m3'}), isTrue);
    final next = shown(w);
    expect(identical(next[0], drawn[0]), isTrue);
    expect(identical(next[1], drawn[1]), isTrue);
    expect(next[2].content, 'Edited m3');

    // The waiting row itself changes (a reaction): it still reads as the
    // same delete, not as the message coming back for a frame.
    expect(
      deliver({
        ...row('m1', 0),
        'reactions': [
          {
            'emoji': '👍',
            'count': 1,
            'reactorIds': ['bob'],
          },
        ],
      }),
      isTrue,
    );
    final reacted = shown(w)[0];
    expect(reacted.retracted, isTrue);
    expect(reacted.deletedAt, at);
    expect(reacted.deletedBy, MessageDeletedBy.author);
    // And it stays the same object while nothing else changes.
    expect(identical(shown(w)[0], reacted), isTrue);
  });

  testWidgets('a window kept for another conversation follows the delete', (
    t,
  ) async {
    final w = await loaded(t);
    final other = RaftChannel({'id': 'c2', 'name': 'other', 'joined': true});
    w.channels = [...w.channels, other];
    final ledger = w.messageDomain.ledger;
    ledger.ingest([
      row('o1', 5, channelId: 'c2'),
    ], expectedGeneration: ledger.generation);
    w.messageDomain.visibleIds['c2'] = {'o1'};
    final window = w.messageDomain.messageWindows.channel('c2')!;
    expect(window.timeline.single.retracted, isFalse);
    deleteForEveryoneLocally(
      w.messageDomain,
      RaftMessage(ledger.message('c2', 'o1')!),
      at,
    );
    w.notifyListeners();
    expect(window.timeline.single.retracted, isTrue);
    restoreLocalDelete(w.messageDomain, 'o1');
    w.notifyListeners();
    expect(window.timeline.single.retracted, isFalse);
  });

  testWidgets('a server switch keeps the waiting deletes', (t) async {
    final w = await loaded(t);
    deleteForEveryoneLocally(w.messageDomain, shownRow(w, 'm1')!, at);
    hideForMeLocally(w.messageDomain, shownRow(w, 'm2')!);
    // Web forgets them only when the session ends (sign-out), never on a
    // server switch: the Undo toast still names them.
    w.messageDomain.messageWindows.switchServer('s2');
    w.messageDomain.messageWindows.switchServer('s1');
    final ledger = w.messageDomain.ledger;
    ledger.ingest([
      row('m1', 0),
      row('m2', 1, senderId: 'carol'),
    ], expectedGeneration: ledger.generation);
    w.messageDomain.visibleIds['c1'] = {'m1', 'm2'};
    final rows = shown(w);
    expect(rows.map((m) => m.id), ['m1']);
    expect(rows.single.retracted, isTrue);
  });

  testWidgets('the server answer to a delete for everyone is kept', (t) async {
    final w = await loaded(t);
    final parent = RaftMessage({...row('m1', 0), 'threadId': 'th1'});
    w.messageDomain.state.threadParent = parent;
    deleteForEveryoneLocally(w.messageDomain, shownRow(w, 'm1')!, at);
    final server = DateTime.utc(2026, 11, 1, 10, 0, 5);
    applyDeletedForEveryone(
      w.messageDomain,
      messageId: 'm1',
      channelId: 'c1',
      deletedAt: server,
    );
    // The store has it now, so it stays whatever this device forgets.
    final held = RaftMessage(w.messageDomain.ledger.message('c1', 'm1')!);
    expect(held.deletedAt, server);
    expect(held.deletedBy, MessageDeletedBy.author);
    expect(shownRow(w, 'm1')!.deletedAt, server);
    expect(w.messageDomain.presentedThreadParent?.deletedAt, server);
    // An Undo arriving late (a second tap) has nothing to bring back.
    restoreLocalDelete(w.messageDomain, 'm1');
    expect(shownRow(w, 'm1')!.retracted, isTrue);
  });

  testWidgets('the server answer to Delete for me is the batch 1 hide', (
    t,
  ) async {
    final w = await loaded(t);
    hideForMeLocally(w.messageDomain, shownRow(w, 'm2')!);
    applyMessageHiddenForMe(w.messageDomain, messageId: 'm2', channelId: 'c1');
    expect(w.messageDomain.ledger.message('c1', 'm2'), isNull);
    expect(shown(w).map((m) => m.id), ['m1', 'm3']);
    // A page read before the hide that still carries the row leaves it out
    // (Web `applyMessageHiddenForMe` marks it hidden on this device).
    final ledger = w.messageDomain.ledger;
    ledger.ingest([
      row('m2', 1, senderId: 'carol'),
    ], expectedGeneration: ledger.generation);
    w.messageDomain.visibleIds['c1']!.add('m2');
    expect(shown(w).map((m) => m.id), ['m1', 'm3']);
  });

  test(
    'a cached revisit after a restart shows the confirmed deletes',
    () async {
      final first = HistoryAuditCase();
      await first.seed();
      final w = first.w.messageDomain;
      deleteForEveryoneLocally(
        w,
        RaftMessage(w.ledger.message('chat', 'm100')!),
        at,
      );
      hideForMeLocally(w, RaftMessage(w.ledger.message('chat', 'm99')!));
      applyDeletedForEveryone(
        w,
        messageId: 'm100',
        channelId: 'chat',
        deletedAt: at,
      );
      applyMessageHiddenForMe(w, messageId: 'm99', channelId: 'chat');
      await first.cache.messageHistory.receiver.settled;
      await first.w.flushCache();
      await first.cache.messageHistory.receiver.settled;
      first.w.dispose();

      // The app starts again on the same device data; the server has not
      // answered yet (its pages wait), so what shows is the saved history.
      final client = HistoryAuditClient()
        ..gate = Completer<void>()
        ..deleted.add(99)
        ..patches[100] = {
          'deletedAt': at.toIso8601String(),
          'deletedBy': 'author',
          'content': 'This message was deleted by its author.',
        };
      final again = WorkspaceController(client, cache: first.cache)
        ..messageDomain.ledger.switchServer('server')
        ..server = RaftRecord({'id': 'server', 'role': 'owner'})
        ..channels = [
          RaftChannel({'id': 'chat', 'type': 'private', 'joined': true}),
        ];
      final opening = again.selectChannel(
        again.channels.single,
        autoRead: false,
      );
      for (var n = 0; n < 20 && again.messageDomain.messages.isEmpty; n++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      final rows = again.messageDomain.timeline();
      expect(rows, isNotEmpty);
      expect(rows.map((m) => m.id), isNot(contains('m99')));
      final deleted = rows.firstWhere((m) => m.id == 'm100');
      expect(deleted.deletedAt, at);
      expect(deleted.deletedBy, MessageDeletedBy.author);
      client.gate!.complete();
      await opening;
      await first.cache.messageHistory.reads.settled;
      await again.flushCache();
      again.dispose();
      await client.dispose();
      await first.client.dispose();
      await first.cache.close();
    },
  );

  /// The app starts again on [first]'s device data while the server's pages
  /// wait, and opens the conversation: what shows is the saved history.
  Future<List<RaftMessage>> afterRestart(HistoryAuditCase first) async {
    await first.cache.messageHistory.receiver.settled;
    await first.w.flushCache();
    await first.cache.messageHistory.receiver.settled;
    first.w.dispose();
    final client = HistoryAuditClient()..gate = Completer<void>();
    final again = WorkspaceController(client, cache: first.cache)
      ..messageDomain.ledger.switchServer('server')
      ..server = RaftRecord({'id': 'server', 'role': 'owner'})
      ..channels = [
        RaftChannel({'id': 'chat', 'type': 'private', 'joined': true}),
      ];
    final opening = again.selectChannel(again.channels.single, autoRead: false);
    for (var n = 0; n < 20 && again.messageDomain.messages.isEmpty; n++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    final rows = again.messageDomain.timeline();
    client.gate!.complete();
    await opening;
    await first.cache.messageHistory.reads.settled;
    await again.flushCache();
    again.dispose();
    await client.dispose();
    await first.client.dispose();
    await first.cache.close();
    return rows;
  }

  bool hiddenLive(HistoryAuditCase c, Map<String, dynamic> payload) => c
      .w
      .messageDomain
      .session
      .messages
      .consumeMessageEvent(RaftEvent('message:hidden', payload));

  test('a hide from another device stays hidden after a restart', () async {
    final first = HistoryAuditCase();
    await first.seed();
    expect(
      hiddenLive(first, const {
        'messageId': 'm99',
        'channelId': 'chat',
        'hidden': true,
      }),
      isTrue,
    );
    final rows = await afterRestart(first);
    expect(rows, isNotEmpty);
    expect(rows.map((m) => m.id), isNot(contains('m99')));
    expect(rows.map((m) => m.id), contains('m98'));
  });

  test(
    'a kept root hidden from another device stays the placeholder',
    () async {
      final first = HistoryAuditCase();
      await first.seed();
      expect(
        hiddenLive(first, const {
          'messageId': 'm97',
          'channelId': 'chat',
          'hidden': true,
          'hiddenForMe': true,
        }),
        isTrue,
      );
      final rows = await afterRestart(first);
      final root = rows.firstWhere((m) => m.id == 'm97');
      expect(root.hiddenForMe, isTrue);
      expect(root.content, '');
      expect(root.json['senderId'], isNull);
      expect(root.json['seq'], '97');
    },
  );

  test(
    'a hide caught up from sync changes stays hidden after a restart',
    () async {
      final first = HistoryAuditCase();
      await first.seed();
      // /api/sync/changes carries the id alone (workspace_live_sync `hideMessage`).
      expect(
        first.w.messageDomain.session.messages.hideMessageForMe('m98'),
        isTrue,
      );
      final rows = await afterRestart(first);
      expect(rows, isNotEmpty);
      expect(rows.map((m) => m.id), isNot(contains('m98')));
    },
  );

  /// A thread on root m100 visited earlier and closed: its saved window
  /// carries its own copy of the root, as `saveWindow(thread: true)` writes it.
  Future<void> saveThreadOfM100(HistoryAuditCase c) async {
    const origin = 'https://verify.invalid';
    final channelWindow = await c.cache.read(
      origin,
      'alice',
      'server',
      'window',
      'chat',
    );
    await c.cache.write(origin, 'alice', 'server', 'thread-window', 'm100', {
      'version': 1,
      'windowKind': 'tail',
      'authority': (channelWindow as Map)['authority'],
      'parentChannelId': 'chat',
      'threadChannelId': 'th100',
      'messages': [
        {
          'id': 'r1',
          'channelId': 'th100',
          'seq': '101',
          'content': 'Reply',
          'senderType': 'user',
          'senderId': 'bob',
        },
      ],
      'hasMore': false,
      'historyLimited': false,
      'parent': c.w.messageDomain.ledger.message('chat', 'm100'),
    });
  }

  Future<Map?> savedThreadRoot(HistoryAuditCase c) async {
    await c.cache.messageHistory.receiver.settled;
    await c.w.flushCache();
    await c.cache.messageHistory.receiver.settled;
    final page = await c.cache.read(
      'https://verify.invalid',
      'alice',
      'server',
      'thread-window',
      'm100',
    );
    return (page as Map?)?['parent'] as Map?;
  }

  Future<void> closeCase(HistoryAuditCase c) async {
    c.w.dispose();
    await c.client.dispose();
    await c.cache.close();
  }

  test('a closed thread saved earlier shows its root deleted', () async {
    final c = HistoryAuditCase();
    await c.seed();
    await saveThreadOfM100(c);
    expect((await savedThreadRoot(c))?['content'], 'Body 100');
    final w = c.w.messageDomain;
    deleteForEveryoneLocally(
      w,
      RaftMessage(w.ledger.message('chat', 'm100')!),
      at,
    );
    applyDeletedForEveryone(
      w,
      messageId: 'm100',
      channelId: 'chat',
      deletedAt: at,
    );
    final root = RaftMessage(
      Map<String, dynamic>.from((await savedThreadRoot(c))!),
    );
    expect(root.deletedAt, at);
    expect(root.deletedBy, MessageDeletedBy.author);
    await closeCase(c);
  });

  test(
    'a closed thread saved earlier shows its hidden root as the placeholder',
    () async {
      final c = HistoryAuditCase();
      await c.seed();
      await saveThreadOfM100(c);
      expect(
        hiddenLive(c, const {
          'messageId': 'm100',
          'channelId': 'chat',
          'hidden': true,
          'hiddenForMe': true,
        }),
        isTrue,
      );
      final root = (await savedThreadRoot(c))!;
      expect(root['hiddenForMe'], isTrue);
      expect(root['content'], '');
      expect(root['senderId'], isNull);
      expect(root['seq'], '100');
      await closeCase(c);
    },
  );

  testWidgets('a thread reopened from Activity draws its root deleted', (
    t,
  ) async {
    final w = await loaded(t);
    final m = w.messageDomain;
    m.ledger.ingest([
      row('r1', 3, channelId: 'th1', senderId: 'carol'),
    ], expectedGeneration: m.ledger.generation);
    m.visibleIds['th1'] = {'r1'};
    // The thread was opened before and closed: its window and its copy of
    // the root stay held for the next visit.
    m.messageWindows.cacheThread(
      liveWindowWrite,
      'm1',
      CachedMessageThread(
        'c1',
        'th1',
        m.replyToken('c1'),
        m.threadResourceAuthority('c1'),
        m.ledger.generation,
        false,
        false,
        RaftMessage({...row('m1', 0), 'threadId': 'th1'}),
      ),
    );
    deleteForEveryoneLocally(m, shownRow(w, 'm1')!, at);
    applyDeletedForEveryone(m, messageId: 'm1', channelId: 'c1', deletedAt: at);
    // Activity opens a thread by its ids, with no root of its own: the held
    // copy is the first one drawn.
    unawaited(
      m.windowReceiver.threads.openThreadLocal('c1', 'm1', navigate: false),
    );
    final parent = m.presentedThreadParent;
    expect(parent?.id, 'm1');
    expect(parent?.deletedAt, at);
    expect(parent?.deletedBy, MessageDeletedBy.author);
    // Let the visit's reads and timers finish.
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    m.windowReceiver.threads.closeThreadLocal(false);
    await t.pump(const Duration(minutes: 1));
  });

  testWidgets('a delete made in a borrowed presentation reaches the source', (
    t,
  ) async {
    final w = await loaded(t);
    final other = RaftChannel({'id': 'c2', 'name': 'other', 'joined': true});
    w.channels = [...w.channels, other];
    final ledger = w.messageDomain.ledger;
    ledger.ingest([
      row('o1', 5, channelId: 'c2'),
    ], expectedGeneration: ledger.generation);
    w.messageDomain.visibleIds['c2'] = {'o1'};
    final window = w.messageDomain.messageWindows.channel('c2')!;
    // A route-local presentation borrows the source's windows; only the
    // source synchronizes them.
    final mirror = WorkspaceController(
      w.client,
      presentationSource: w,
      ownsClient: false,
    );
    addTearDown(mirror.dispose);
    var sourceNotified = 0;
    void count() => sourceNotified++;
    w.addListener(count);
    addTearDown(() => w.removeListener(count));

    deleteForEveryoneLocally(
      mirror.messageDomain,
      RaftMessage(ledger.message('c2', 'o1')!),
      at,
    );
    expect(window.timeline.single.retracted, isTrue);
    expect(sourceNotified, greaterThan(0));
    restoreLocalDelete(mirror.messageDomain, 'o1');
    expect(window.timeline.single.retracted, isFalse);
  });

  test('a sync-change hide of a row only the saved history holds', () async {
    final first = HistoryAuditCase();
    await first.seed();
    // Not loaded in this session any more; the device still has it saved.
    final m = first.w.messageDomain;
    m.ledger.remove('chat', 'm96');
    m.visibleIds['chat']!.remove('m96');
    m.session.messages.hideMessageForMe('m96');
    final rows = await afterRestart(first);
    expect(rows, isNotEmpty);
    expect(rows.map((m) => m.id), isNot(contains('m96')));
    expect(rows.map((m) => m.id), contains('m95'));
  });
}
