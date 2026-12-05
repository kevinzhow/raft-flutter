// #395: a reader who stays on a message list, or comes back to one, must keep
// their place. Two things moved them, both on a pane visible the whole time:
//
//  * Nothing records a conversation's reading position when the view leaves
//    it. The position left behind is whatever was last written, so a reader
//    who opened a channel at a restored position and then read on to its
//    latest end comes back to that old row, and a reader who was reading in
//    the middle comes back to the latest end. Both halves are tested here:
//    they disagree about the same missing write, and a fix that refuses to
//    act on the stale position passes one and breaks the other.
//  * `applyWindow` found the rows that arrived after the previous latest row
//    by its index, and read a missing row (`indexWhere` returning -1) as
//    "nothing arrived". With the previous latest row gone from the window,
//    the reader's own message stopped returning them to the latest end.
//
// The window loses rows during an ordinary session, so neither needs anything
// unusual: `MessageHistoryMemory` releases bodies around the reading anchor on
// idle maintenance passes, which drops ids from the visible window and marks
// that side as having more.
//
// The write on leaving is only as good as what it knows. Whether the reader
// is at the latest end is the answer for the conversation whose rows the
// viewport shows. One that showed no row of its own, because its first page
// is still in flight or because the pane was hidden for the whole visit, has
// no answer of its own, and the one it would inherit reads as "read to the
// end". Spending that on it erases the position it was holding, so both of
// those leave with no write at all.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/agent_typing_store.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/data/workspace_messages.dart';
import 'package:raft_flutter/features/chat_view.dart';
import 'package:raft_flutter/features/message_timeline.dart';
import 'package:raft_flutter/features/thread_unread_jump.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'message_presentation_test.dart' show MessageAdapter, fixture;
import 'support/live_frame_stability.dart';

const _rows = 120;

/// A timeline row's own key, not the keys of the widgets inside it.
final _rowKey = RegExp(r'^c\d+-m-\d+$');
bool _isRowKey(String key) => _rowKey.hasMatch(key);

Map<String, dynamic> _row(int i, {String? sender, String channel = 'c1'}) => {
  'id': '$channel-m-$i',
  'channelId': channel,
  'seq': '${i + 1}',
  'senderId': sender ?? (i % 3 == 0 ? 'bob' : 'carol'),
  'senderName': sender ?? (i % 3 == 0 ? 'bob' : 'carol'),
  'senderType': 'user',
  'createdAt': DateTime.utc(
    2026,
    11,
    23,
    8,
  ).add(Duration(minutes: i * 7)).toIso8601String(),
  'content': 'message $i in a conversation that is long enough to scroll',
};

class _Chat {
  _Chat(this.tester, this.w, this.api, this.pane);
  final WidgetTester tester;
  final WorkspaceController w;
  final MessageAdapter api;

  /// Whether the pane holding the conversation is the one on screen. A hidden
  /// pane stays mounted and laid out with its `TickerMode` off, as the section
  /// pager keeps it.
  final ValueNotifier<bool> pane;

  ScrollPosition get position => tester
      .state<ScrollableState>(
        find
            .descendant(
              of: find.byType(RaftMessageTimeline),
              matching: find.byType(Scrollable),
            )
            .first,
      )
      .position;

  double get distanceFromLatest => position.maxScrollExtent - position.pixels;

  /// Whether the chat offers its "back to the latest" control.
  bool get showsJumpToLatest {
    final found = find.byType(ChatBottomControls).evaluate();
    return found.isNotEmpty &&
        (found.first.widget as ChatBottomControls).showBottom;
  }

  /// The topmost row the timeline paints.
  String get topVisibleRow {
    final rows = paintedRows(
      tester,
      of: find.byType(RaftMessageTimeline),
      where: _isRowKey,
    ).entries.toList()..sort((a, b) => a.value.top.compareTo(b.value.top));
    return rows.first.key;
  }

  ListSurface get surface => ListSurface(
    position: () => position,
    rows: () => paintedRows(
      tester,
      of: find.byType(RaftMessageTimeline),
      where: _isRowKey,
    ),
  );

  /// Someone else says something.
  void arrive(int i, {String sender = 'bob', String channel = 'c1'}) {
    final row = _row(i, sender: sender, channel: channel);
    w.messageDomain.ledger.ingest([
      row,
    ], expectedGeneration: w.messageDomain.ledger.generation);
    w.messageDomain.visibleIds[channel]!.add(row['id'] as String);
    w.notifyListeners();
  }

  /// An existing row changes in place: a reaction, an edit.
  void update(String id, Map<String, dynamic> fields) {
    w.messageDomain.ledger.ingestUpdate({
      'id': id,
      'channelId': 'c1',
      ...fields,
    }, expectedGeneration: w.messageDomain.ledger.generation);
    w.notifyListeners();
  }

  /// An idle maintenance pass releases bodies, as
  /// `MessageHistoryMemory._releaseBodies` does: the ledger drops them, the
  /// visible window drops their ids, and the trimmed side gains more. The
  /// real pass publishes what it trimmed (`w.context.changed()`), so this one
  /// does too. Pass [project] as false to hold the trim back for the next
  /// frame, which is a release that lands in the same projection as an
  /// arrival.
  void releaseBodies(
    Set<String> ids, {
    bool newer = false,
    bool project = true,
  }) {
    w.messageDomain.ledger.releaseBodies('c1', ids);
    w.messageDomain.visibleIds['c1']!.removeAll(ids);
    if (newer) w.messageDomain.state.hasNewer = true;
    if (project) w.notifyListeners();
  }

  /// The reader opens another tab, or comes back to the conversation.
  Future<void> showPane(bool showing) async {
    pane.value = showing;
    await tester.pumpAndSettle();
  }

  /// The reader picks a conversation from the sidebar.
  Future<void> select(String channel) async {
    await tester.runAsync(
      () => w.selectChannel(_named(channel), autoRead: false),
    );
    await tester.pumpAndSettle();
  }

  /// The reader picks a cold conversation and the network does not answer: its
  /// first page is in flight, so it has no rows of its own to show.
  Future<void> selectWhileLoading(String channel) async {
    await tester.runAsync(() async {
      unawaited(w.selectChannel(_named(channel), autoRead: false));
    });
    await settleRealWork(
      () => api.calls.any((call) => call.path == '/messages/channel/$channel'),
    );
    expect(w.messageDomain.state.channelLoading, true);
  }

  RaftChannel _named(String channel) =>
      w.channels.firstWhere((c) => c.id == channel);

  Future<void> readBackThroughHistory() async {
    position.jumpTo(position.maxScrollExtent - position.viewportDimension * 3);
    await tester.pumpAndSettle();
  }

  /// Lets real asynchronous work (an HTTP round trip, the composer settling a
  /// send) run while the widget tree keeps painting, until [done] or a bound.
  Future<void> settleRealWork(bool Function() done) async {
    for (var i = 0; i < 200 && !done(); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(done(), true, reason: 'the real work never settled');
  }
}

Future<_Chat> _open(
  WidgetTester tester, {
  List<String> channels = const ['c1'],
  Set<String> cold = const {},
  void Function(WorkspaceController w)? beforeMount,
}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = const Size(900, 700);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final (w, api) = (await tester.runAsync(() => fixture('owner')))!;
  addTearDown(w.dispose);
  final pane = ValueNotifier(true);
  addTearDown(pane.dispose);
  api.routes['GET /agents'] = (_) => [];
  api.routes['GET /servers/s1/members'] = (_) => [];
  w.messageDomain.ledger.switchServer('s1');
  w.channels = [
    for (final id in channels)
      RaftChannel({'id': id, 'name': id, 'joined': true}),
  ];
  w.channel = w.channels.first;
  for (final id in channels) {
    // A cold channel has nothing of its own on the device, and the network
    // never answers for it: its first page stays in flight.
    final rows = cold.contains(id)
        ? const <Map<String, dynamic>>[]
        : [for (var i = 0; i < _rows; i++) _row(i, channel: id)];
    if (rows.isNotEmpty) {
      w.messageDomain.ledger.ingest(
        rows,
        expectedGeneration: w.messageDomain.ledger.generation,
      );
    }
    w.messageDomain.visibleIds[id] = {
      for (final row in rows) row['id'] as String,
    };
    api.routes['GET /messages/channel/$id'] = cold.contains(id)
        ? (_) => Completer<Map<String, dynamic>>().future
        : (_) => {'messages': rows};
    api.routes['GET /tasks/channel/$id'] = (_) => {'tasks': []};
    api.routes['POST /channels/$id/read'] = (_) => {};
  }
  beforeMount?.call(w);
  await tester.pumpWidget(
    MaterialApp(
      theme: raftTheme().copyWith(platform: TargetPlatform.linux),
      home: Scaffold(
        body: ValueListenableBuilder(
          valueListenable: pane,
          builder: (_, showing, _) => TickerMode(
            enabled: showing,
            child: RaftChatView(controller: w),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });
  return _Chat(tester, w, api, pane);
}

void main() {
  testWidgets(
    'a channel return does not resume a position the reader read past',
    (tester) async {
      // A durable position restored from disk, as `MessageHistoryPositions`
      // writes it before the first publish of the channel.
      final chat = await _open(
        tester,
        channels: ['c1', 'c2'],
        beforeMount: (w) => w.messageWindows.saveReadingAnchor(
          'c1',
          ReadingAnchor('c1-m-4', 0),
        ),
      );
      expect(
        paintedRows(
          tester,
          of: find.byType(RaftMessageTimeline),
          where: _isRowKey,
        ).keys,
        contains('c1-m-4'),
        reason: 'the restored position opens the channel',
      );

      // The reader reads the rest of the channel and rests at the latest end.
      chat.position.jumpTo(chat.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(chat.distanceFromLatest, lessThanOrEqualTo(100));
      expect(chat.showsJumpToLatest, false);

      // They glance at another channel and come back.
      await chat.select('c2');
      await chat.select('c1');

      expect(
        chat.distanceFromLatest,
        lessThanOrEqualTo(100),
        reason: 'the reader left c1 at its latest end and must return there',
      );
      expect(
        chat.showsJumpToLatest,
        false,
        reason: 'a reader at the latest end is offered no jump',
      );
    },
  );

  // The other half of the same rule, and the one that decides which fix is
  // right: a reader who was reading above the latest end must come back to
  // their row. Refusing to act on a used position would pass the test above
  // and break this one.
  testWidgets('a channel return resumes the position the reader left at', (
    tester,
  ) async {
    final chat = await _open(tester, channels: ['c1', 'c2']);
    await chat.readBackThroughHistory();
    final reading = chat.topVisibleRow;
    expect(reading, isNot('c1-m-${_rows - 1}'));

    // They read another channel for longer than a reading anchor's own
    // lifetime, so the return goes through the durable position.
    await chat.select('c2');
    await tester.runAsync(
      () => Future<void>.delayed(ReadingAnchor.lifetime * 2),
    );
    await tester.pumpAndSettle();
    await chat.select('c1');

    expect(
      chat.topVisibleRow,
      reading,
      reason: 'the reader comes back to the row they were reading',
    );
  });

  // A conversation visited from a hidden pane never takes a frame that shows
  // its own rows, so nothing recomputes the reader's place in it.
  testWidgets('a channel visited while the chat pane is hidden keeps its '
      'reading position', (tester) async {
    final chat = await _open(
      tester,
      channels: ['c1', 'c2', 'c3'],
      beforeMount: (w) =>
          w.messageWindows.saveReadingAnchor('c2', ReadingAnchor('c2-m-4', 0)),
    );
    chat.position.jumpTo(chat.position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(chat.distanceFromLatest, lessThanOrEqualTo(100));

    // The reader opens the Tasks tab, then picks two channels from the
    // sidebar without ever looking at the conversation.
    await chat.showPane(false);
    await chat.select('c2');
    await chat.select('c3');
    expect(
      chat.w.messageWindows.readingAnchor('c2')?.messageKey,
      'c2-m-4',
      reason: 'c2 showed the reader no row, so leaving it records nothing',
    );

    // Back on the conversation, c2 opens where it was left.
    await chat.showPane(true);
    await chat.select('c2');
    expect(
      paintedRows(
        tester,
        of: find.byType(RaftMessageTimeline),
        where: _isRowKey,
      ).keys,
      contains('c2-m-4'),
      reason: 'the reader returns to the row c2 held for them',
    );
  });

  // The same hidden visit, over a window that cannot show the reader's row.
  // The window holds only the newest rows, as a cached bucket does, and the
  // position being held names an older one. What publishes sits at the latest
  // end, so a write on leaving reads as "read to the end" and drops that row.
  testWidgets('a hidden visit to a channel holding only its newest rows keeps '
      'the older position', (tester) async {
    final chat = await _open(
      tester,
      channels: ['c1', 'c2', 'c3'],
      beforeMount: (w) {
        w.messageDomain.visibleIds['c2']!.removeWhere(
          (id) => int.parse(id.split('-').last) < _rows - 20,
        );
        w.messageWindows.saveReadingAnchor('c2', ReadingAnchor('c2-m-4', 0));
      },
    );
    chat.position.jumpTo(chat.position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(chat.distanceFromLatest, lessThanOrEqualTo(100));

    await chat.showPane(false);
    await chat.select('c2');
    await chat.select('c3');
    expect(
      chat.w.messageWindows.readingAnchor('c2')?.messageKey,
      'c2-m-4',
      reason: 'c2 showed the reader no row, so leaving it records nothing',
    );
  });

  // The same rule one step earlier: a channel the device has nothing of shows
  // no row until the network answers.
  testWidgets('a channel left before its first page lands keeps its reading '
      'position', (tester) async {
    final chat = await _open(
      tester,
      channels: ['c1', 'c2', 'c3'],
      cold: const {'c2'},
      beforeMount: (w) =>
          w.messageWindows.saveReadingAnchor('c2', ReadingAnchor('c2-m-4', 0)),
    );
    chat.position.jumpTo(chat.position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(chat.distanceFromLatest, lessThanOrEqualTo(100));

    await chat.selectWhileLoading('c2');
    expect(
      chat.w.messageDomain.timeline(),
      isEmpty,
      reason: 'c2 has no page to publish yet',
    );

    // The reader stops waiting and picks another channel.
    await chat.select('c3');
    expect(
      chat.w.messageWindows.readingAnchor('c2')?.messageKey,
      'c2-m-4',
      reason: 'c2 showed the reader no row, so leaving it records nothing',
    );
  });

  testWidgets('an own message returns to the latest end after the previous '
      'tail leaves the window', (tester) async {
    final chat = await _open(tester);
    // Arrivals move the latest end past the row the mount centred on, so an
    // idle release of the newest row leaves that centre in place.
    for (var i = 0; i < 4; i++) {
      chat.arrive(_rows + i);
      await tester.pumpAndSettle();
    }
    await chat.readBackThroughHistory();
    expect(chat.distanceFromLatest, greaterThan(100));

    // An idle maintenance pass releases the newest row, and the reader's own
    // message lands from their other device in the same projection: the row
    // the arrival would be counted from is the one that left.
    chat.releaseBodies({'c1-m-${_rows + 3}'}, project: false);
    chat.arrive(_rows + 4, sender: 'alice');
    await tester.pumpAndSettle();

    expect(
      chat.distanceFromLatest,
      lessThanOrEqualTo(100),
      reason: 'the reader\'s own message returns them to the latest end',
    );
    expect(
      paintedRows(
        tester,
        of: find.byType(RaftMessageTimeline),
        where: _isRowKey,
      ).keys,
      contains('c1-m-${_rows + 4}'),
      reason: 'the message they just sent must be on screen',
    );
  });

  // The optimistic row keeps its key when the server copy replaces it
  // (`WorkspaceMessages.messageKey` holds `optimistic-<randomId>` for as long
  // as this session owns that id), so a confirmation is an edit of the tail
  // row and not a new one. This holds that, and the end pinning around it.
  testWidgets('an outstanding send keeps the reader at the latest end', (
    tester,
  ) async {
    final chat = await _open(tester);
    chat.api.routes['GET /attachments/upload-capabilities'] = (_) => {};
    String? randomId;
    final answer = Completer<Map<String, dynamic>>();
    chat.api.routes['POST /v2/messages'] = (request) {
      randomId = (request.data as Map?)?['randomId'] as String?;
      return answer.future;
    };

    // The reader sends. The optimistic row publishes before the answer.
    Future<bool>? sending;
    await tester.runAsync(() async {
      sending = chat.w.send('a message the reader is sending now');
    });
    await chat.settleRealWork(
      () => chat.w.messageDomain.timeline().last.id != 'c1-m-${_rows - 1}',
    );
    final pending = chat.w.messageDomain.timeline().last;
    expect(WorkspaceMessages.isPendingSend(pending), true);
    final key = chat.w.messageDomain.messageKey(pending);
    expect(key, startsWith('optimistic-'));
    expect(chat.distanceFromLatest, lessThanOrEqualTo(100));

    // Someone else speaks while that send is still outstanding.
    chat.arrive(_rows + 1, sender: 'carol');
    await tester.pumpAndSettle();
    expect(
      chat.distanceFromLatest,
      lessThanOrEqualTo(100),
      reason: 'an arrival beside an outstanding send keeps the latest end',
    );

    // The server confirms, with the id it assigned.
    bool? accepted;
    sending!.then((value) => accepted = value).ignore();
    await tester.runAsync(() async {
      answer.complete({
        'message': {..._row(_rows + 80, sender: 'alice'), 'randomId': randomId},
      });
    });
    await chat.settleRealWork(() => accepted != null);
    expect(accepted, true);

    final confirmed = chat.w.messageDomain.timeline().last;
    expect(confirmed.id, 'c1-m-${_rows + 80}');
    expect(
      chat.w.messageDomain.messageKey(confirmed),
      key,
      reason:
          'the confirmed row keeps the optimistic presentation key, so the '
          'timeline edits that row instead of re-keying its tail',
    );
    expect(WorkspaceMessages.isPendingSend(confirmed), false);
    expect(
      chat.distanceFromLatest,
      lessThanOrEqualTo(100),
      reason: 'a confirmation keeps the reader at the latest end',
    );
  });

  testWidgets('live frames keep a reader at the latest end in place', (
    tester,
  ) async {
    final chat = await _open(tester);
    final watch = LiveFrameWatch(tester, chat.surface);
    await _sweep(chat, watch, Pinning.end);
    watch.expectSteady();
  });

  testWidgets('live frames keep a reader above the latest end in place', (
    tester,
  ) async {
    final chat = await _open(tester);
    await chat.readBackThroughHistory();
    final watch = LiveFrameWatch(tester, chat.surface);
    await _sweep(chat, watch, Pinning.rows);
    watch.expectSteady();
  });
}

/// Every live frame a mounted conversation takes while nobody touches it.
Future<void> _sweep(_Chat chat, LiveFrameWatch watch, Pinning hold) async {
  final w = chat.w;
  var next = _rows;

  await watch.land(
    'a message from someone else',
    hold,
    () => chat.arrive(next++),
  );

  await watch.land(
    'a reaction on an existing row',
    hold,
    () => chat.update('c1-m-40', {
      'reactions': [
        {'emoji': '👍', 'count': 2},
      ],
    }),
  );

  await watch.land(
    'an edit of an existing row',
    hold,
    () => chat.update('c1-m-41', {
      'content': 'message 41 after its author fixed a typo',
      'editedAt': DateTime.utc(2026, 11, 23, 9).toIso8601String(),
    }),
  );

  await watch.land('an agent typing line', hold, () {
    AgentTypingStore.of(w.client).receive(
      const RaftEvent('agent:typing', {
        'agentId': 'a1',
        'serverId': 's1',
        'channelId': 'c1',
        'parentMessageId': null,
        'callId': 'call-1',
        'state': 'start',
        'expiresAt': 0,
      }),
    );
  });

  await watch.land('a read receipt frame', hold, () {
    w.readReceipts.acceptDetail('c1', {
      'peerReadStates': [
        {'peerKind': 'human', 'peerId': 'bob', 'maxReadSeq': 2},
      ],
    });
    w.readReceipts.consumeEvent(
      const RaftEvent('scope_read:updated', {
        'scopeId': 'c1',
        'peerKind': 'human',
        'peerId': 'bob',
        'maxReadSeq': 90,
      }),
    );
  });

  await watch.land(
    'an idle release of distant bodies',
    hold,
    () => chat.releaseBodies({'c1-m-0', 'c1-m-1', 'c1-m-2'}),
  );

  await watch.land(
    'another message from someone else',
    hold,
    () => chat.arrive(next++),
  );
}
