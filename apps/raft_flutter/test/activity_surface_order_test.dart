// ActivitySurfaceOrder: where each Activity row sorts (task #396, Kevin's
// order; an intentional divergence from Web's last-activity sort).
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/activity_shown_rows.dart';
import 'package:raft_flutter/features/activity_surface_order.dart';

String _at(int minute) =>
    '2026-10-10T09:${minute.toString().padLeft(2, '0')}:00Z';

Map<String, dynamic> _row(String id, int minute, {int unread = 0}) => {
  'kind': 'channel',
  'channelId': id,
  'lastMessageAt': _at(minute),
  'unreadCount': unread,
};

/// A row with the activity seq a read cursor is judged against.
Map<String, dynamic> _seqRow(
  String id,
  int minute,
  int seq, {
  int unread = 0,
}) => {..._row(id, minute, unread: unread), 'latestActivitySeq': '$seq'};

/// The keys of [rows] as [order] shows them.
List<String> _shown(
  ActivitySurfaceOrder order,
  List<Map<String, dynamic>> rows, {
  BigInt? Function(String scope)? readThrough,
}) {
  order.observe(rows, readThrough: readThrough);
  return [
    for (final row in ActivityShownRows().order(rows, order))
      row['channelId'] as String,
  ];
}

void main() {
  late ActivitySurfaceOrder order;
  setUp(
    () =>
        order = ActivitySurfaceOrder.of(Object())
          ..bind('alice@s1', viewer: 'alice'),
  );

  final served = [
    _row('a', 50),
    _row('b', 40, unread: 1),
    _row('c', 30),
    _row('d', 20, unread: 2),
  ];

  test('the cold start is the server order', () {
    expect(_shown(order, served), ['a', 'b', 'c', 'd']);
  });

  test('an unread row that gets more messages stays in place', () {
    _shown(order, served);
    expect(
      _shown(order, [
        served[0],
        served[1],
        served[2],
        _row('d', 55, unread: 3),
      ]),
      ['a', 'b', 'c', 'd'],
    );
  });

  test('a read row that turns unread moves to the top', () {
    _shown(order, served);
    expect(
      _shown(order, [
        served[0],
        served[1],
        _row('c', 55, unread: 1),
        served[3],
      ]),
      ['c', 'a', 'b', 'd'],
    );
  });

  test('reading, or the reader\'s own reply, moves nothing', () {
    _shown(order, served);
    // b read, then a reply of the reader's own in it: newer, still read.
    expect(_shown(order, [served[0], _row('b', 40), served[2], served[3]]), [
      'a',
      'b',
      'c',
      'd',
    ]);
    expect(_shown(order, [served[0], _row('b', 58), served[2], served[3]]), [
      'a',
      'b',
      'c',
      'd',
    ]);
  });

  test('the reader\'s own message never surfaces a row, even counted unread '
      'by an answer that predates their read', () {
    _shown(order, served);
    _shown(order, [served[0], _row('b', 40), served[2], served[3]]);
    expect(
      _shown(order, [
        served[0],
        {..._row('b', 58, unread: 1), 'lastMessageSenderId': 'alice'},
        served[2],
        served[3],
      ]),
      ['a', 'b', 'c', 'd'],
    );
  });

  test('a refetch that lags a live message does not move the row back', () {
    _shown(order, served);
    final live = [served[0], served[1], _row('c', 55, unread: 1), served[3]];
    expect(_shown(order, live), ['c', 'a', 'b', 'd']);
    expect(_shown(order, [...served]), ['c', 'a', 'b', 'd']);
    expect(_shown(order, [...live]), ['c', 'a', 'b', 'd']);
  });

  test('a removed row leaves the others in their order', () {
    _shown(order, served);
    _shown(order, [served[0], served[1], _row('c', 55, unread: 1), served[3]]);
    expect(_shown(order, [served[0], _row('c', 55, unread: 1), served[3]]), [
      'c',
      'a',
      'd',
    ]);
  });

  test('while holding, a move waits for flush; the row updates in place', () {
    _shown(order, served);
    order.holding = true;
    final moved = [served[0], served[1], _row('c', 55, unread: 1), served[3]];
    expect(_shown(order, moved), ['a', 'b', 'c', 'd']);
    expect(order.hasPending, isTrue);
    order.holding = false;
    expect(order.flush(), {'channel:c'});
    expect(_shown(order, moved), ['c', 'a', 'b', 'd']);
  });

  test(
    'while holding, a new row above the list waits; the next page shows',
    () {
      _shown(order, served);
      order.holding = true;
      expect(
        _shown(order, [_row('n', 59, unread: 1), ...served, _row('z', 10)]),
        ['a', 'b', 'c', 'd', 'z'],
      );
      order.holding = false;
      order.flush();
      expect(
        _shown(order, [_row('n', 59, unread: 1), ...served, _row('z', 10)]),
        ['n', 'a', 'b', 'c', 'd', 'z'],
      );
    },
  );

  test('a held move applies at the next observation without a hold', () {
    _shown(order, served);
    order.holding = true;
    _shown(order, [served[0], served[1], _row('c', 55, unread: 1), served[3]]);
    order.holding = false;
    expect(
      _shown(order, [
        served[0],
        served[1],
        _row('c', 55, unread: 1),
        served[3],
      ]),
      ['c', 'a', 'b', 'd'],
    );
    expect(order.hasPending, isFalse);
  });

  test('a held move the reader reads before it applies is dropped', () {
    _shown(order, served);
    order.holding = true;
    _shown(order, [served[0], served[1], _row('c', 55, unread: 1), served[3]]);
    _shown(order, [served[0], served[1], _row('c', 55), served[3]]);
    order.holding = false;
    expect(order.flush(), isEmpty);
    expect(_shown(order, [served[0], served[1], _row('c', 55), served[3]]), [
      'a',
      'b',
      'c',
      'd',
    ]);
  });

  test('a row read where the list did not see it, then unread again, moves '
      'to the top', () {
    _shown(order, served);
    order.noteReads([_row('b', 40)]);
    expect(
      _shown(order, [
        served[0],
        _row('b', 56, unread: 1),
        served[2],
        served[3],
      ]),
      ['b', 'a', 'c', 'd'],
    );
  });

  test('a read seen elsewhere survives a stale rebuild of the list, and the '
      'next unread still moves the row', () {
    _shown(order, served);
    order.holding = true;
    _shown(order, [...served]);
    order.noteReads([_row('b', 40)]);
    order.holding = false;
    _shown(order, [...served]);
    expect(
      _shown(order, [
        served[0],
        _row('b', 56, unread: 1),
        served[2],
        served[3],
      ]),
      ['b', 'a', 'c', 'd'],
    );
  });

  test('a row marked unread by hand after a read seen elsewhere moves nothing, '
      'nor does its next message', () {
    _shown(order, served);
    order.noteReads([_row('b', 40)]);
    _shown(order, [served[0], _row('b', 40), served[2], served[3]]);
    // Mark as unread: the same activity, unread again.
    expect(
      _shown(order, [
        served[0],
        _row('b', 40, unread: 1),
        served[2],
        served[3],
      ]),
      ['a', 'b', 'c', 'd'],
    );
    expect(
      _shown(order, [
        served[0],
        _row('b', 56, unread: 2),
        served[2],
        served[3],
      ]),
      ['a', 'b', 'c', 'd'],
    );
  });

  group('a read no window carries (the row sits past their first page)', () {
    final listed = [_seqRow('a', 50, 90), _seqRow('b', 40, 40, unread: 1)];
    final again = [listed[0], _seqRow('b', 56, 41, unread: 1)];

    test('the read ledger still makes the next message a move', () {
      _shown(order, listed);
      expect(
        _shown(
          order,
          again,
          readThrough: (scope) => scope == 'b' ? BigInt.from(40) : null,
        ),
        ['b', 'a'],
      );
    });

    test('a cursor short of what the row showed moves nothing', () {
      _shown(order, listed);
      expect(
        _shown(
          order,
          again,
          readThrough: (scope) => scope == 'b' ? BigInt.from(39) : null,
        ),
        ['a', 'b'],
      );
    });

    test('nothing known for the scope moves nothing', () {
      _shown(order, listed);
      expect(_shown(order, again, readThrough: (_) => null), ['a', 'b']);
    });
  });

  test('a read seen elsewhere drops a held move of that row', () {
    _shown(order, served);
    order.holding = true;
    _shown(order, [served[0], served[1], _row('c', 55, unread: 1), served[3]]);
    order.noteReads([_row('c', 55)]);
    order.holding = false;
    expect(order.flush(), isEmpty);
  });

  group('rows that share a time', () {
    final tied = [
      _row('a', 40),
      _row('b', 40, unread: 1),
      _row('c', 40),
      _row('d', 40, unread: 1),
    ];

    test('keep their order when an unread one is listed first', () {
      _shown(order, tied);
      expect(_shown(order, [_row('d', 40, unread: 2), ...tied.take(3)]), [
        'a',
        'b',
        'c',
        'd',
      ]);
    });

    test('keep their order under a hold when a moved one is listed first', () {
      _shown(order, tied);
      order.holding = true;
      expect(
        _shown(order, [_row('c', 45, unread: 1), tied[0], tied[1], tied[3]]),
        ['a', 'b', 'c', 'd'],
      );
      order.holding = false;
      order.flush();
      expect(
        _shown(order, [_row('c', 45, unread: 1), tied[0], tied[1], tied[3]]),
        ['c', 'a', 'b', 'd'],
      );
    });

    test('put a row that moves to their time above them', () {
      _shown(order, [...tied, _row('e', 30)]);
      expect(_shown(order, [...tied, _row('e', 40, unread: 1)]), [
        'e',
        'a',
        'b',
        'c',
        'd',
      ]);
    });
  });

  test('the reader\'s own event never surfaces an Artifact row', () {
    Map<String, dynamic> artifact(int minute, {int unread = 0}) => {
      'kind': 'object',
      'objectKind': 'artifact',
      'objectId': 'art1',
      'lastActivityAt': _at(minute),
      'latestEvent': {
        'eventKind': 'comment',
        'actor': {'type': 'user', 'id': 'alice', 'name': 'Alice'},
        'at': _at(minute),
      },
      'unreadCount': unread,
    };
    List<String> keys(List<Map<String, dynamic>> rows) {
      order.observe(rows);
      return [
        for (final row in ActivityShownRows().order(rows, order))
          '${row['channelId'] ?? row['objectId']}',
      ];
    }

    keys([served[0], artifact(45), served[2]]);
    expect(keys([served[0], artifact(58, unread: 1), served[2]]), [
      'a',
      'art1',
      'c',
    ]);
  });

  test('an agent whose id matches the reader\'s still surfaces a row', () {
    _shown(order, served);
    expect(
      _shown(order, [
        served[0],
        served[1],
        {
          ..._row('c', 55, unread: 1),
          'lastMessageSenderType': 'agent',
          'lastMessageSenderId': 'alice',
        },
        served[3],
      ]),
      ['c', 'a', 'b', 'd'],
    );
  });

  test('another identity starts over from the server order', () {
    _shown(order, served);
    _shown(order, [served[0], served[1], _row('c', 55, unread: 1), served[3]]);
    order.bind('alice@s2', viewer: 'alice');
    expect(
      _shown(order, [
        served[0],
        served[1],
        _row('c', 35, unread: 1),
        served[3],
      ]),
      ['a', 'b', 'c', 'd'],
    );
  });
}
