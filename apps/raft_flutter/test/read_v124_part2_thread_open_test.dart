// Source: packages/web/src/store/threadStore.ts (openThread: reopenedUnread,
// 404 = no replies yet) at v1.24.0-source.1
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/user_activity.dart';

import 'message_context_transition_test.dart' show row;
import 'message_presentation_test.dart' show fixture;

void main() {
  test('[BP-READ-067] picking the thread that is already open and unread again reads it', () async {
    final (w, api) = await fixture('member');
    addTearDown(w.dispose);
    w.setForeground(true);
    RaftUserActivity.mark();
    w.messageDomain.ledger.switchServer('s1');
    api.routes['GET /channels/c1/threads/parent'] = (_) => {
      'threadChannelId': 'thread-1',
    };
    api.routes['GET /messages/context/parent'] = (_) => {
      'messages': [row('parent', 'c1', 1)],
    };
    final replies = [row('r1', 'thread-1', 1), row('r2', 'thread-1', 2)];
    api.routes['GET /messages/channel/thread-1'] = (_) => {
      'messages': replies,
      'hasMore': false,
    };
    final readCursors = <int>[];
    api.routes['POST /channels/thread-1/read'] = (request) {
      final seq = int.parse((request.data as Map)['seq'].toString());
      readCursors.add(seq);
      return {'maxReadSeq': seq, 'readStateVersion': readCursors.length};
    };
    api.routes['GET /channels/unread'] = (_) => {'channels': {}};
    Future<void> open() => w.openThreadIdentity(
      parentChannelId: 'c1',
      parentMessageId: 'parent',
      initialThreadChannelId: 'thread-1',
      navigate: false,
    );
    w.navigation.navigate(w.location.withQuery({'thread': 'c1:parent'}));
    w.conversationReads.unread = {'thread-1': 2};
    await open();
    expect(readCursors, [2], reason: 'opening reads through the visible tail');

    // While the reader is above the tail, a new reply remains unread until
    // they open the thread again and its newer page is shown.
    final reply = row('r3', 'thread-1', 3)
      ..['senderId'] = 'bob'
      ..['senderType'] = 'user';
    replies.add(reply);
    w.conversationReads.setTimelineAtBottom('thread-1', false);
    w.conversationReads.receiveUnread(reply);
    expect(w.conversationReads.unread['thread-1'], 1);
    expect(readCursors, [2]);
    await open();
    expect(readCursors, [2, 3], reason: 're-picking reads the new reply');
    expect(w.conversationReads.unread['thread-1'] ?? 0, 0);
  });
}
