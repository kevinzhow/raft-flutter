import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/message_hidden_for_me.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/chat_view.dart';
import 'package:raft_ui/raft_ui.dart';

import 'message_presentation_test.dart' show fixture;

/// `message:hidden` (#proj-chat:#65, server #18123): the server tells this
/// person's own devices that they hid a message. It leaves the lists here, or,
/// for a thread root that keeps its replies, becomes the server's placeholder.
/// Web: components/message/messageHiddenForMe.ts and socketBridge's handler.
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
  };

  test('only the server own event shape is read', () {
    expect(
      readHiddenForMe(const {
        'messageId': 'm1',
        'channelId': 'c1',
        'hidden': true,
      }),
      (messageId: 'm1', channelId: 'c1', hiddenForMe: false),
    );
    expect(
      readHiddenForMe(const {
        'messageId': 'm1',
        'channelId': 'c1',
        'hidden': true,
        'hiddenForMe': true,
      }),
      (messageId: 'm1', channelId: 'c1', hiddenForMe: true),
    );
    // Not this event: no `hidden: true`, a missing or empty id, no payload.
    expect(
      readHiddenForMe(const {'messageId': 'm1', 'channelId': 'c1'}),
      isNull,
    );
    expect(readHiddenForMe(const {'messageId': 'm1', 'hidden': true}), isNull);
    expect(
      readHiddenForMe(const {
        'messageId': '',
        'channelId': 'c1',
        'hidden': true,
      }),
      isNull,
    );
    expect(readHiddenForMe(null), isNull);
    expect(readHiddenForMe('m1'), isNull);
  });

  Future<WorkspaceController> loaded(WidgetTester t) async {
    final (w, _) = (await t.runAsync(() => fixture('member')))!;
    addTearDown(w.dispose);
    w.messageDomain.ledger.switchServer('s1');
    w.messageDomain.ledger.ingest([
      row('m1', 0),
      row('m2', 1),
    ], expectedGeneration: w.messageDomain.ledger.generation);
    w.messageDomain.visibleIds['c1'] = {'m1', 'm2'};
    return w;
  }

  bool deliver(WorkspaceController w, Map<String, dynamic> payload) => w
      .messageDomain
      .session
      .messages
      .consumeMessageEvent(RaftEvent('message:hidden', payload));

  testWidgets('a hide leaves nothing of the message on this device', (t) async {
    final w = await loaded(t);
    expect(
      deliver(w, const {'messageId': 'm1', 'channelId': 'c1', 'hidden': true}),
      isTrue,
    );
    expect(w.messageDomain.ledger.message('c1', 'm1'), isNull);
    expect(w.messageDomain.visibleIds['c1'], {'m2'});
    // The other message is untouched.
    expect(w.messageDomain.ledger.message('c1', 'm2')?['content'], 'Body m2');
  });

  testWidgets('a hidden thread root becomes the server placeholder', (t) async {
    final w = await loaded(t);
    expect(
      deliver(w, const {
        'messageId': 'm1',
        'channelId': 'c1',
        'hidden': true,
        'hiddenForMe': true,
      }),
      isTrue,
    );
    final held = w.messageDomain.ledger.message('c1', 'm1');
    expect(held, isNotNull);
    expect(RaftMessage(held!).hiddenForMe, isTrue);
    // A reload brings the placeholder and nothing else: no words, no sender.
    expect(held['content'], '');
    expect(held['senderName'], isNull);
    expect(held['senderId'], isNull);
    expect(w.messageDomain.visibleIds['c1'], {'m1', 'm2'});
  });

  testWidgets('the placeholder keeps the place, time and thread of its row', (
    t,
  ) async {
    final w = await loaded(t);
    final ledger = w.messageDomain.ledger;
    ledger.ingest([
      {...row('m2', 1), 'threadId': 'th2'},
      row('m3', 2),
    ], expectedGeneration: ledger.generation);
    w.messageDomain.visibleIds['c1'] = {'m1', 'm2', 'm3'};
    expect(
      deliver(w, const {
        'messageId': 'm2',
        'channelId': 'c1',
        'hidden': true,
        'hiddenForMe': true,
      }),
      isTrue,
    );
    // The server's own placeholder carries the row's structure
    // (personalMessageVisibility.ts `personalTimelineWireRows`: id, channelId,
    // seq, threadId, createdAt). Without them the hidden root sorts to the top
    // of the channel, loses its clock and forgets the thread it opened.
    final held = ledger.message('c1', 'm2');
    expect(held?['seq'], 2);
    expect(
      held?['createdAt'],
      DateTime.utc(2026, 11, 1, 9, 1).toIso8601String(),
    );
    expect(held?['threadId'], 'th2');
    expect(ledger.messages('c1').map((r) => r['id']), ['m1', 'm2', 'm3']);
  });

  testWidgets('the open thread parent becomes the placeholder as well', (
    t,
  ) async {
    final w = await loaded(t);
    // The panel keeps its own copy of the root (state.threadParent), which no
    // ledger write reaches. Web patches the one store both read.
    w.messageDomain.state.threadParent = RaftMessage({
      ...row('m1', 0),
      'threadId': 'th1',
    });
    expect(
      deliver(w, const {
        'messageId': 'm1',
        'channelId': 'c1',
        'hidden': true,
        'hiddenForMe': true,
      }),
      isTrue,
    );
    final parent = w.messageDomain.presentedThreadParent;
    expect(parent?.hiddenForMe, isTrue);
    expect(parent?.content, '');
    expect(parent?.json['senderName'], isNull);
    // The panel still knows which thread it is showing.
    expect(parent?.json['threadId'], 'th1');
  });

  testWidgets('the open thread parent is hidden with no row left to find', (
    t,
  ) async {
    final w = await loaded(t);
    // A sync change carries the id alone, and the channel the panel is showing
    // need not be loaded here any more. The panel's copy answers to the id, so
    // it does not wait on a conversation that holds the row.
    w.messageDomain.state.threadParent = RaftMessage({
      ...row('m9', 5),
      'channelId': 'c9',
      'threadId': 'th9',
    });
    expect(w.messageDomain.session.messages.hideMessageForMe('m9'), isTrue);
    final parent = w.messageDomain.presentedThreadParent;
    expect(parent?.hiddenForMe, isTrue);
    expect(parent?.content, '');
    expect(parent?.json['channelId'], 'c9');
    // Once the panel's copy is the placeholder there is nothing left to hide.
    expect(w.messageDomain.session.messages.hideMessageForMe('m9'), isFalse);
  });

  testWidgets('a hide of a message this device never held changes nothing', (
    t,
  ) async {
    final w = await loaded(t);
    expect(
      deliver(w, const {
        'messageId': 'gone',
        'channelId': 'c1',
        'hidden': true,
      }),
      isFalse,
    );
    expect(w.messageDomain.ledger.messages('c1'), hasLength(2));
    // A payload that is not this event is ignored outright.
    expect(deliver(w, const {'messageId': 'm1'}), isFalse);
    expect(w.messageDomain.ledger.messages('c1'), hasLength(2));
  });

  testWidgets('a sync change carries only the id and still finds the row', (
    t,
  ) async {
    final w = await loaded(t);
    // RFC 082: `{entity: message, op: delete}` after being away. Web's
    // `hideMessage` dep gets the id alone and looks for the conversation
    // holding it.
    expect(w.messageDomain.session.messages.hideMessageForMe('m2'), isTrue);
    expect(w.messageDomain.ledger.message('c1', 'm2'), isNull);
    expect(w.messageDomain.visibleIds['c1'], {'m1'});
    expect(w.messageDomain.session.messages.hideMessageForMe('m2'), isFalse);
  });

  testWidgets('the timeline drops the row without a refresh', (t) async {
    final (w, transport) = (await t.runAsync(() => fixture('member')))!;
    addTearDown(w.dispose);
    transport.routes['GET /agents'] = (_) => [];
    transport.routes['GET /servers/s1/members'] = (_) => [];
    transport.routes['GET /tasks'] = (_) => [];
    w.messageDomain.ledger.switchServer('s1');
    w.messageDomain.ledger.ingest([
      row('m1', 0),
      row('m2', 1),
    ], expectedGeneration: w.messageDomain.ledger.generation);
    w.messageDomain.visibleIds['c1'] = {'m1', 'm2'};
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

    w.messageDomain.session.event(
      RaftEvent('message:hidden', const {
        'messageId': 'm1',
        'channelId': 'c1',
        'hidden': true,
      }),
    );
    await t.pumpAndSettle();
    expect(find.text('Body m1'), findsNothing);
    expect(find.text('Body m2'), findsOneWidget);
  });
}
