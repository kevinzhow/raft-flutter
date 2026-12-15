import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/resource_row_reconcile.dart';

import 'activity_incremental_refresh_test.dart' show channelRow;

Map<String, dynamic> threadRow(String id, {String seq = '10'}) => {
  'kind': 'thread',
  'threadChannelId': id,
  'parentChannelId': 'parent',
  'latestActivityMessageId': 'r$seq',
  'latestActivitySeq': seq,
  'replyCount': 1,
  'unreadCount': 0,
};

void main() {
  ActivityLiveFrontier live(int seq) =>
      (seq: BigInt.from(seq), until: DateTime.utc(2026, 12, 12));

  test('a task keeps a newer reply and accepts the served waiting state', () {
    final served = {
      ...threadRow('thread', seq: '10'),
      'conversationKind': 'task',
      'waiting': {'since': '2026-12-10T01:00:00Z', 'via': 'assign'},
    };
    final shown = {
      ...threadRow('thread', seq: '11'),
      'conversationKind': 'task',
    };
    final first = reconcileActivityWindow(
      incoming: [served],
      current: [shown],
      hasMore: false,
      preserveTail: false,
      localFrontiers: {'thread:thread': live(11)},
    ).rows.single;
    expect(first['waiting'], served['waiting']);
    expect(first['latestActivitySeq'], '11');
    served.remove('waiting');
    final next = reconcileActivityWindow(
      incoming: [served],
      current: [first],
      hasMore: false,
      preserveTail: false,
      localFrontiers: {'thread:thread': live(11)},
    ).rows.single;
    expect(next.containsKey('waiting'), isFalse);
    expect(next['latestActivitySeq'], '11');
  });

  test('item keys follow Source getInboxItemKey', () {
    expect(activityItemKey(channelRow(1)), 'channel:ch1');
    expect(activityItemKey(threadRow('t1')), 'thread:t1');
    expect(
      activityItemKey({'kind': 'mention_action', 'id': 'a1', 'channelId': 'c'}),
      'mention_action:a1',
    );
  });

  test('reconcile keeps unchanged row objects and the loaded tail', () {
    final current = [for (var i = 0; i < 40; i++) channelRow(i)];
    final incoming = [
      {...channelRow(0), 'lastMessagePreview': 'changed'},
      for (var i = 1; i < 30; i++) channelRow(i),
    ];
    final result = reconcileActivityWindow(
      incoming: incoming,
      current: current,
      hasMore: true,
      preserveTail: true,
      localFrontiers: {},
    );
    expect(result.rows, hasLength(40));
    expect(result.rows.first['lastMessagePreview'], 'changed');
    expect(identical(result.rows.first, current.first), isFalse);
    for (var i = 1; i < 40; i++) {
      expect(identical(result.rows[i], current[i]), isTrue, reason: '$i');
    }
  });

  test('reconcile without tail preservation accepts the served window', () {
    final current = [for (var i = 0; i < 40; i++) channelRow(i)];
    final result = reconcileActivityWindow(
      incoming: [for (var i = 0; i < 30; i++) channelRow(i)],
      current: current,
      hasMore: true,
      preserveTail: false,
      localFrontiers: {},
    );
    expect(result.rows, hasLength(30));
  });

  test('reconcile de-duplicates a row moved into the served window', () {
    final current = [for (var i = 0; i < 40; i++) channelRow(i)];
    final result = reconcileActivityWindow(
      incoming: [
        channelRow(35, seq: 5000),
        for (var i = 0; i < 29; i++) channelRow(i),
      ],
      current: current,
      hasMore: true,
      preserveTail: true,
      localFrontiers: {},
    );
    expect(result.rows.where((r) => r['channelId'] == 'ch35'), hasLength(1));
    expect(result.rows.first['channelId'], 'ch35');
    expect(result.rows, hasLength(40));
  });

  test('a delivered preview survives a list with an older display seq', () {
    final shown = {
      ...channelRow(1, seq: 8, unread: 2),
      'lastMessageAt': '2026-12-10T00:01:00Z',
    };
    final answer = reconcileActivityWindow(
      current: [shown],
      incoming: [
        {...channelRow(2), 'lastMessageAt': '2026-12-10T00:02:00Z'},
        {
          'kind': 'object',
          'objectKind': 'artifact',
          'objectId': 'art1',
          'lastActivityAt': '2026-12-10T00:01:30Z',
        },
        channelRow(3),
        {
          ...channelRow(1, seq: 7),
          'readState': {
            'latestActivity': {'seq': '9'},
          },
        },
      ],
      hasMore: false,
      preserveTail: false,
      localFrontiers: {},
    );
    expect(answer.rows[1]['objectId'], 'art1');
    expect(answer.rows[2], same(shown));
    expect(answer.unreadDelta, 2);
  });

  test('newer local activity survives a stale response; newer served wins', () {
    final local = {...threadRow('t1', seq: '20'), 'unreadCount': 1};
    final current = [threadRow('t0'), local];
    final frontiers = {'thread:t1': live(20)};
    final stale = reconcileActivityWindow(
      incoming: [
        threadRow('t0'),
        threadRow('t1', seq: '10'),
      ],
      current: current,
      hasMore: false,
      preserveTail: false,
      localFrontiers: frontiers,
    );
    expect(identical(stale.rows.first, local), isTrue);
    expect(stale.unreadDelta, 1);
    expect(frontiers, contains('thread:t1'));
    final fresh = reconcileActivityWindow(
      incoming: [
        threadRow('t1', seq: '21'),
        threadRow('t0'),
      ],
      current: stale.rows,
      hasMore: false,
      preserveTail: false,
      localFrontiers: frontiers,
    );
    expect(fresh.rows.first['latestActivitySeq'], '21');
    expect(frontiers, isEmpty);
  });

  test('live message advances only on a strictly newer seq', () {
    final row = threadRow('t1', seq: '10');
    expect(
      advanceActivityRow(row, {'id': 'old', 'channelId': 't1', 'seq': 9}),
      isNull,
    );
    expect(
      advanceActivityRow(row, {'id': 'x', 'channelId': 't1', 'seq': null}),
      isNull,
    );
    expect(
      advanceActivityRow(row, {'id': 'x', 'channelId': 'other', 'seq': 11}),
      isNull,
    );
    final next = advanceActivityRow(row, {
      'id': 'new',
      'channelId': 't1',
      'seq': 11,
      'content': 'Reply',
      'createdAt': 'now',
    })!;
    expect(next['latestActivityMessageId'], 'new');
    expect(next['latestActivitySeq'], '11');
    expect(next['replyCount'], 2);
    expect(next['lastReplyAt'], 'now');
  });

  test('read projection clears only fully read rows', () {
    final row = {...channelRow(1), 'unreadCount': 3};
    expect(identical(projectFullyRead(row, BigInt.from(998)), row), isTrue);
    expect(projectFullyRead(row, BigInt.from(999))['unreadCount'], 0);
    expect(identical(projectFullyRead(row, null), row), isTrue);
  });
}
