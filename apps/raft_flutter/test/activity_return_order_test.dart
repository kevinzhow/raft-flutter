// Task #396, Kevin's Activity order (an intentional divergence from Web's
// last-activity sort): a row moves only when it turns from read to unread, to
// the top, and never under the reader's finger or scroll. Opening, reading,
// replying and refetching move nothing, so returning from a conversation shows
// the order the reader left (ActivitySurfaceOrder, ActivitySurfaceHold).
//
// The server lists a new message in the inbox about a second after the socket
// announces it (source_activity_unread_store.dart), so every answer here is
// the one served before the live messages.
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/device_preferences.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/workspace_view.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'message_presentation_test.dart' show MessageAdapter;
import 'support/app_services_fixture.dart';

class _Client extends RaftClient {
  _Client(MessageAdapter api)
    : super(
        origin: 'https://example.invalid',
        sessionStore: MemorySessionStore(),
        transport: Dio()..httpClientAdapter = api,
      );
  final ingress = StreamController<RaftEvent>.broadcast(sync: true);
  @override
  Stream<RaftEvent> get events => ingress.stream;
  @override
  Future<void> dispose() async {
    await ingress.close();
    await super.dispose();
  }
}

String _at(int hour, [int minute = 0]) =>
    '2026-10-10T${hour.toString().padLeft(2, '0')}:'
    '${minute.toString().padLeft(2, '0')}:00Z';

Map<String, dynamic> _message(
  String channel,
  int seq, {
  String sender = 'bob',
  int minute = 0,
}) => {
  'id': '$channel-m$seq',
  'channelId': channel,
  'seq': '$seq',
  'senderType': 'user',
  'senderId': sender,
  'senderName': sender == 'alice' ? 'Alice' : 'Bob',
  'content': 'Message $seq in $channel',
  'createdAt': _at(10, minute),
};

Map<String, dynamic> _readState(String id, int seq, int unread) => {
  'kind': 'present',
  'maxReadSeq': '${seq - unread}',
  'readStateVersion': 1,
  'latestActivity': {'messageId': '$id-m$seq', 'seq': '$seq'},
};

Map<String, dynamic> _channel(String id, int seq, int hour, {int unread = 0}) =>
    {
      'kind': 'channel',
      'channelId': id,
      'channelName': id,
      'channelType': 'channel',
      'lastMessageId': '$id-m$seq',
      'lastMessagePreview': 'Message $seq in $id',
      'lastMessageSenderType': 'user',
      'lastMessageSenderId': 'bob',
      'lastMessageSenderName': 'Bob',
      'lastMessageAt': _at(hour),
      'latestActivitySeq': '$seq',
      'readState': _readState(id, seq, unread),
      'unreadCount': unread,
      'firstUnreadMessageId': unread > 0 ? '$id-m${seq - unread + 1}' : null,
      'hasMention': false,
    };

Map<String, dynamic> _thread(
  String id,
  String parent,
  int seq,
  int hour, {
  int unread = 0,
}) => {
  'kind': 'thread',
  'threadChannelId': id,
  'parentChannelId': parent,
  'parentChannelName': parent,
  'parentChannelType': 'channel',
  'parentMessageId': '$id-parent',
  'parentMessagePreview': 'Parent of $id',
  'latestActivityMessageId': '$id-m$seq',
  'latestActivityPreview': 'Message $seq in $id',
  'latestActivitySenderType': 'user',
  'latestActivitySenderId': 'bob',
  'latestActivitySenderName': 'Bob',
  'lastActivityAt': _at(hour),
  'lastReplyAt': _at(hour),
  'replyCount': 3,
  'isFollowing': true,
  'latestActivitySeq': '$seq',
  'readState': _readState(id, seq, unread),
  'unreadCount': unread,
  'firstUnreadMessageId': unread > 0 ? '$id-m${seq - unread + 1}' : null,
  'hasMention': false,
};

/// Newest first: c1 9h, t1 8h (unread), c2 7h (unread), t2 6h (unread, its
/// latest reply older than every row above it), c3 5h.
List<Map<String, dynamic>> _rows() => [
  _channel('c1', 50, 9),
  _thread('t1', 'c1', 40, 8, unread: 2),
  _channel('c2', 30, 7, unread: 1),
  _thread('t2', 'c2', 20, 6, unread: 1),
  _channel('c3', 10, 5),
];

/// [_rows] below a full first page: the shared store's window ends at x29, so
/// no window it accepts carries c2, while the list's fifty rows reach it.
List<Map<String, dynamic>> _pagedRows() => [..._longRows(), ..._rows()];

/// A row whose read state is the server's own: [read] is the cursor it knows
/// and [frontier] the newest activity in that cursor's seq domain, which a
/// partial read or a reply-less thread leaves past the seq the row displays.
Map<String, dynamic> _withReadState(
  Map<String, dynamic> row, {
  required int read,
  required int frontier,
  int version = 1,
}) => {
  ...row,
  'readState': {
    'kind': 'present',
    'maxReadSeq': '$read',
    'readStateVersion': version,
    'latestActivity': {
      'messageId': '${row['channelId']}-m$frontier',
      'seq': '$frontier',
    },
  },
};

/// c1 read above c2 unread: the pair the read-ledger cases below start from.
List<Map<String, dynamic>> _ledgerRows() => [
  _channel('c1', 50, 9),
  _channel('c2', 30, 7, unread: 1),
];

/// [_ledgerRows] with c2 read through 29 and a reply at 31 it has not read,
/// above the seq 30 it displays: a read at 30 is a partial read.
List<Map<String, dynamic>> _partialReadRows() => [
  _ledgerRows()[0],
  _withReadState(_channel('c2', 30, 7, unread: 2), read: 29, frontier: 31),
];

/// [_ledgerRows] with a joint conversation in place of c2: its
/// `latestActivitySeq` is this server's display seq while its read cursor is
/// the canonical storage server's, so the two never compare (Web
/// `applyDoneEvent` answers `joint` rather than compare them).
List<Map<String, dynamic>> _jointRows() => [
  _ledgerRows()[0],
  _joint(_channel('j1', 10, 7, unread: 1), read: 500, frontier: 501),
];

Map<String, dynamic> _joint(
  Map<String, dynamic> row, {
  required int read,
  required int frontier,
  int version = 1,
}) => {
  ..._withReadState(row, read: read, frontier: frontier, version: version),
  'channelType': 'joint',
};

/// Thirty read channels a minute apart, newest first, for a list that scrolls.
List<Map<String, dynamic>> _longRows() => [
  for (var i = 0; i < 30; i++)
    {
      ..._channel('x$i', 100 + i, 9),
      'lastMessageAt':
          '2026-10-10T09:${(59 - i).toString().padLeft(2, '0')}:00Z',
    },
];

class _Rig {
  _Rig(
    this.tester, {
    required this.width,
    this.rows = _rows,
    this.toAnswer = false,
  });
  final WidgetTester tester;
  final double width;
  final List<Map<String, dynamic>> Function() rows;

  /// Whether the server offers the To answer filter.
  final bool toAnswer;
  late MessageAdapter api;
  late _Client client;
  late WorkspaceController w;

  /// What GET /channels/inbox answers.
  late List<Map<String, dynamic>> served;

  bool get phone => width < 768;

  Future<void> frames([int n = 12]) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    for (var i = 0; i < n; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  void _conversation(String id, int latest) {
    final messages = [
      for (var n = latest - 4; n <= latest; n++)
        if (n > 0) _message(id, n),
    ];
    api.routes['GET /messages/channel/$id'] = (_) => {'messages': messages};
    for (final m in messages) {
      api.routes['GET /messages/context/${m['id']}'] = (_) => {
        'messages': messages,
        'targetMessageId': m['id'],
        'hasOlder': false,
        'hasNewer': false,
      };
    }
    api.routes['GET /messages/context/$id-parent'] = (_) => {
      'messages': [
        {..._message('c1', 1), 'id': '$id-parent'},
      ],
    };
    api.routes['GET /channels/$id/followers'] = (_) => [];
    for (final path in ['read', 'read-all']) {
      api.routes['POST /channels/$id/$path'] = (_) => {
        'maxReadSeq': latest,
        'readStateVersion': 2,
      };
    }
  }

  Future<void> mount() async {
    SharedPreferences.setMockInitialValues({});
    await tester.runAsync(DevicePreferences.load);
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    api = MessageAdapter();
    api.routes['POST /auth/login'] = (_) => {
      'accessToken': 'fixture-only',
      'refreshToken': 'fixture-only',
      'user': {'id': 'alice'},
    };
    final made = (await tester.runAsync(() async {
      final client = _Client(api);
      await client.login('fixture', 'fixture');
      client.selectServer('s1');
      return (client, WorkspaceController(client, mobileNavigation: phone));
    }))!;
    client = made.$1;
    w = made.$2;
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      w.dispose();
    });
    w.server = RaftRecord({'id': 's1', 'role': 'owner'});
    served = rows();
    w.channels = [
      for (final row in served)
        if (row['kind'] == 'channel')
          RaftChannel({
            'id': row['channelId'],
            'name': row['channelId'],
            'joined': true,
          }),
    ];
    w.loading = false;
    w.connected = true;
    // The session starts the shared Activity store at server selection
    // (SessionScope ServerSelectionStage.domains).
    w.activityUnread.start();
    w.messageDomain.ledger.switchServer('s1');
    w.section = 'activity';
    // The window the request asks for: the shared store reads the first page
    // (source_activity_unread_store `_firstPageLimit`, 30 rows), the list
    // reads fifty (`activityPageSize`).
    api.routes['GET /channels/inbox'] = (request) {
      final query = request.queryParameters;
      final offset = int.tryParse('${query['offset']}') ?? 0;
      final limit = int.tryParse('${query['limit']}') ?? served.length;
      final page = served.skip(offset).take(limit).toList();
      return {
        'items': page,
        'totalCount': served.length,
        'totalUnreadCount': served.fold<int>(
          0,
          (sum, row) => sum + (row['unreadCount'] as int),
        ),
        'hasMore': offset + page.length < served.length,
      };
    };
    api.routes['GET /agents'] = (_) => [];
    api.routes['GET /servers/s1/members'] = (_) => [];
    api.routes['GET /channels/unread'] = (_) => {'channels': {}};
    for (final c in w.channels) {
      api.routes['GET /channels/${c.id}'] = (_) => c.json;
    }
    api.routes['GET /channels/threads/followed'] = (_) => {'threads': []};
    for (final row in served) {
      final id = (row['threadChannelId'] ?? row['channelId']) as String;
      _conversation(id, int.parse(row['latestActivitySeq'] as String));
    }
    api.routes['POST /feature-flags/evaluate'] = (request) => {
      'evaluations': [
        if (toAnswer)
          for (final key in request.data['keys'] as List)
            {'key': key, 'enabled': key == 'to_answer_list'},
      ],
    };
    api.routes['GET /actions/to-answer'] = (_) => {'count': 0, 'items': []};
    api.routes['GET /servers/s1/setup-projection'] = (_) => {
      'phase': 'complete',
      'surface': 'complete',
      'blocksChat': false,
    };
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(dark: false),
        home: withAppServices(
          WorkspaceView(
            controller: w,
            appearance: RaftAppearance(),
            onAppearance: (_) async {},
            onLogout: () async {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// The Activity rows on screen, top to bottom.
  List<String> order() {
    final pattern = RegExp(r'^activity-(thread|channel|dm)-');
    final cards = <(double, String)>[];
    for (final element
        in find
            .byWidgetPredicate(
              (widget) =>
                  widget.key is ValueKey<String> &&
                  pattern.hasMatch((widget.key! as ValueKey<String>).value),
            )
            .evaluate()) {
      final box = element.renderObject;
      if (box is! RenderBox || !box.attached) continue;
      final key = (element.widget.key! as ValueKey<String>).value;
      cards.add((box.localToGlobal(Offset.zero).dy, key.substring(9)));
    }
    cards.sort((a, b) => a.$1.compareTo(b.$1));
    return [for (final (_, key) in cards) key];
  }

  Future<void> open(String key) async {
    await tester.tap(find.byKey(ValueKey('activity-$key')));
    await frames(30);
    await tester.pumpAndSettle();
  }

  /// Back to the list: every distinct order it paints on the way, with time
  /// for the store's convergence re-reads (0.7 s, 1.5 s, 3 s).
  Future<List<List<String>>> back() async {
    final backKey = find.byKey(const Key('mobile-detail-back'));
    if (phone && backKey.evaluate().isNotEmpty) {
      await tester.tap(backKey);
    } else {
      await tester.binding.handlePopRoute();
    }
    final seen = <List<String>>[];
    void note() {
      final now = order();
      if (now.isNotEmpty && (seen.isEmpty || seen.last.join() != now.join())) {
        seen.add(now);
      }
    }

    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      note();
      if (i % 4 == 0) await frames(1);
    }
    await tester.pumpAndSettle();
    note();
    return seen;
  }

  /// Every distinct order painted over [seconds] (the store re-reads at
  /// 0.7 s, 1.5 s and 3 s after a live message).
  Future<List<List<String>>> watch({double seconds = 4}) async {
    final seen = <List<String>>[order()];
    for (var i = 0; i < seconds * 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (i % 4 == 0) await frames(1);
      final now = order();
      if (now.join() != seen.last.join()) seen.add(now);
    }
    return seen;
  }

  /// Screen y of each row card painted inside the list's viewport.
  Map<String, double> visible() {
    final viewport = tester.getRect(find.byType(CustomScrollView).first);
    final pattern = RegExp(r'^activity-(thread|channel|dm)-');
    return {
      for (final element
          in find
              .byWidgetPredicate(
                (widget) =>
                    widget.key is ValueKey<String> &&
                    pattern.hasMatch((widget.key! as ValueKey<String>).value),
              )
              .evaluate())
        if (element.renderObject case final RenderBox box
            when box.attached &&
                box.localToGlobal(Offset.zero).dy >= viewport.top &&
                box.localToGlobal(Offset.zero).dy < viewport.bottom)
          (element.widget.key! as ValueKey<String>).value.substring(9): box
              .localToGlobal(Offset.zero)
              .dy,
    };
  }

  /// What the [key] row shows: its preview and unread badge.
  ({bool preview, int? badge}) content(String key, String preview) {
    final card = find.byKey(ValueKey('activity-$key'));
    final badge = find.descendant(
      of: card,
      matching: find.byType(RaftSidebarUnreadCount),
    );
    return (
      preview: find
          .descendant(of: card, matching: find.textContaining(preview))
          .evaluate()
          .isNotEmpty,
      badge: badge.evaluate().isEmpty
          ? null
          : tester.widget<RaftSidebarUnreadCount>(badge.first).count,
    );
  }

  /// Every distinct [content] of [key] over [seconds], while its card is
  /// built.
  Future<List<({bool preview, int? badge})>> watchContent(
    String key,
    String preview, {
    double seconds = 4,
  }) async {
    final card = find.byKey(ValueKey('activity-$key'));
    final seen = <({bool preview, int? badge})>[];
    for (var i = 0; i <= seconds * 10; i++) {
      if (i > 0) await tester.pump(const Duration(milliseconds: 100));
      if (i % 4 == 0) await frames(1);
      if (card.evaluate().isEmpty) continue;
      final now = content(key, preview);
      if (seen.isEmpty || now != seen.last) seen.add(now);
    }
    return seen;
  }

  /// Scrolls the list away from the top and waits until held moves apply.
  Future<void> scrollAway() async {
    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, -400),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
  }

  /// Time for a move to apply and the list to settle.
  Future<void> settle() async {
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
  }

  Future<void> push(String name, Map<String, dynamic> payload) async {
    client.ingress.add(RaftEvent(name, payload));
    await frames(4);
  }

  /// A message in [channel] the inbox does not list yet.
  Future<void> live(
    String channel,
    int seq, {
    String sender = 'bob',
    int minute = 0,
  }) => push(
    'message:new',
    _message(channel, seq, sender: sender, minute: minute),
  );
}

const _start = [
  'channel-c1',
  'thread-t1',
  'channel-c2',
  'thread-t2',
  'channel-c3',
];

void main() {
  for (final width in [390.0, 1440.0]) {
    final px = '${width.toInt()}px';

    testWidgets('$px the cold start shows the server order', (tester) async {
      final rig = _Rig(tester, width: width);
      await rig.mount();
      expect(await rig.watch(), [_start]);
    });

    testWidgets('$px a read row that turns unread moves to the top, and only '
        'it moves', (tester) async {
      final rig = _Rig(tester, width: width);
      await rig.mount();
      await rig.live('c3', 11, minute: 1);
      expect((await rig.watch()).last, [
        'channel-c3',
        'channel-c1',
        'thread-t1',
        'channel-c2',
        'thread-t2',
      ]);
      expect(await rig.watch(seconds: 1), hasLength(1));
    });

    testWidgets('$px an unread row that gets more messages stays in place', (
      tester,
    ) async {
      final rig = _Rig(tester, width: width);
      await rig.mount();
      await rig.live('t2', 21, minute: 1);
      await rig.live('c2', 31, minute: 2);
      expect(await rig.watch(), [_start]);
    });

    testWidgets('$px opening an unread row moves nothing on return', (
      tester,
    ) async {
      final rig = _Rig(tester, width: width);
      await rig.mount();
      await rig.open('channel-c2');
      expect(await rig.back(), [_start]);
    });

    testWidgets('$px replying in the opened row moves nothing', (tester) async {
      final rig = _Rig(tester, width: width);
      await rig.mount();
      await rig.live('c3', 11, minute: 1);
      await rig.watch();
      final before = rig.order();
      await rig.open('channel-c2');
      await rig.live('c2', 31, sender: 'alice', minute: 2);
      await rig.push('message:updated', {
        ..._message('c2', 31, sender: 'alice', minute: 2),
        'content': 'Edited',
      });
      expect(await rig.back(), [before]);
    });

    testWidgets('$px opening a thread whose latest reply is older than other '
        'rows leaves every row in place', (tester) async {
      final rig = _Rig(tester, width: width);
      await rig.mount();
      await rig.open('thread-t2');
      expect(await rig.back(), [_start]);
    });

    testWidgets('$px a background activity:changed while a row is open '
        'moves nothing on return', (tester) async {
      final rig = _Rig(tester, width: width);
      await rig.mount();
      await rig.open('thread-t1');
      await rig.push('activity:changed', {
        'serverId': 's1',
        'source': 'object',
      });
      await rig.frames(30);
      expect(await rig.back(), [_start]);
    });

    testWidgets('$px while a row is open, a live message moves only a read row '
        'that turns unread', (tester) async {
      final rig = _Rig(tester, width: width);
      await rig.mount();
      await rig.open('thread-t1');
      await rig.live('t2', 21, minute: 1);
      await rig.live('c3', 11, minute: 2);
      expect((await rig.back()).last, [
        'channel-c3',
        'channel-c1',
        'thread-t1',
        'channel-c2',
        'thread-t2',
      ]);
    });

    testWidgets('$px a refresh that serves newer times for read rows does not '
        'reshuffle', (tester) async {
      final rig = _Rig(tester, width: width);
      await rig.mount();
      // The reader replied in c3 and t2 from another device: newer, read.
      rig.served = [
        {..._channel('c3', 12, 10), 'lastMessageSenderId': 'alice'},
        _thread('t2', 'c2', 22, 10)..['lastActivityAt'] = _at(9, 30),
        _channel('c1', 50, 9),
        _thread('t1', 'c1', 40, 8, unread: 2),
        _channel('c2', 30, 7, unread: 1),
      ];
      await rig.push('rooms:joined', {});
      expect(await rig.watch(), [_start]);
    });

    testWidgets('$px a move under a held finger waits until 500 ms after it '
        'lifts', (tester) async {
      final rig = _Rig(tester, width: width);
      await rig.mount();
      final finger = await tester.startGesture(
        tester.getCenter(find.byKey(const ValueKey('activity-channel-c1'))),
      );
      await rig.live('c3', 11, minute: 1);
      await tester.pump(const Duration(milliseconds: 300));
      expect(rig.order(), _start);
      await finger.cancel();
      await tester.pump(const Duration(milliseconds: 400));
      expect(rig.order(), _start);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(rig.order().first, 'channel-c3');
    });
  }

  for (final width in [390.0, 1440.0]) {
    testWidgets('${width.toInt()}px a row a live message moved never shows '
        'older data again after a row is opened', (tester) async {
      final rig = _Rig(tester, width: width);
      await rig.mount();
      await rig.live('c3', 11, minute: 1);
      expect(rig.content('channel-c3', 'Message 11 in c3'), (
        preview: true,
        badge: 1,
      ));
      await rig.open('thread-t1');
      if (rig.phone) await tester.binding.handlePopRoute();
      expect(await rig.watchContent('channel-c3', 'Message 11 in c3'), [
        (preview: true, badge: 1),
      ]);
    });
  }

  testWidgets('1440px with a row open beside the list, a move waits until '
      '500 ms after a finger on the list lifts', (tester) async {
    final rig = _Rig(tester, width: 1440);
    await rig.mount();
    await rig.open('thread-t1');
    final before = rig.order();
    final finger = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('activity-channel-c1'))),
    );
    await rig.live('c3', 11, minute: 1);
    await tester.pump(const Duration(milliseconds: 300));
    expect(rig.order(), before);
    await finger.cancel();
    await tester.pump(const Duration(milliseconds: 400));
    expect(rig.order(), before);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(rig.order().first, 'channel-c3');
    await rig.watch();
  });

  testWidgets('a move during a scroll waits until 500 ms after the scroll '
      'stops; away from the top the rows on screen keep their place and the '
      'pill counts the rows that moved up', (tester) async {
    final rig = _Rig(tester, width: 1440, rows: _longRows);
    await rig.mount();
    final list = find.byType(CustomScrollView).first;
    final finger = await tester.startGesture(tester.getCenter(list));
    for (var i = 0; i < 10; i++) {
      await finger.moveBy(const Offset(0, -40));
      await tester.pump(const Duration(milliseconds: 50));
    }
    final held = rig.visible();
    // Two read rows below the screen turn unread mid-scroll.
    await rig.live('x28', 129, minute: 1);
    await rig.live('x29', 130, minute: 2);
    // The finger rests before it lifts, so the list does not fling.
    await tester.pump(const Duration(milliseconds: 300));
    expect(rig.visible(), held);
    await finger.up();
    await tester.pump();
    final settled = rig.visible();
    expect(settled, held);
    await tester.pump(const Duration(milliseconds: 400));
    expect(rig.visible(), settled);
    expect(find.byType(RaftNewUpdatesButton), findsNothing);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(rig.visible(), settled);
    expect(find.text('2 new updates'), findsOneWidget);
    // One more turns unread right after the batch, with no input.
    await rig.live('x27', 128, minute: 3);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(rig.visible(), settled);
    expect(find.text('3 new updates'), findsOneWidget);
    await rig.watch(seconds: 4);
    expect(rig.visible(), settled);
    expect(find.text('3 new updates'), findsOneWidget);
    await tester.tap(find.byType(RaftNewUpdatesButton));
    await tester.pumpAndSettle();
    expect(rig.order().take(4), [
      'channel-x27',
      'channel-x29',
      'channel-x28',
      'channel-x0',
    ]);
    expect(find.byType(RaftNewUpdatesButton), findsNothing);
  });

  for (final width in [390.0, 1440.0]) {
    testWidgets('${width.toInt()}px a move held when the list closes applies '
        'by its return, and never later', (tester) async {
      final rig = _Rig(tester, width: width, toAnswer: true);
      await rig.mount();
      final finger = await tester.startGesture(
        tester.getCenter(find.byKey(const ValueKey('activity-channel-c1'))),
      );
      await rig.live('c3', 11, minute: 1);
      await finger.cancel();
      // The reader switches to To answer before the move applies.
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.byKey(const ValueKey('inbox-filter-button')));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(
        find.textContaining('To answer', findRichText: true).last,
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('inbox-filter-clear')));
      await rig.frames();
      await tester.pumpAndSettle();
      const moved = [
        'channel-c3',
        'channel-c1',
        'thread-t1',
        'channel-c2',
        'thread-t2',
      ];
      expect(rig.order(), moved);
      // A touch with nothing new moves nothing once it settles.
      final touch = await tester.startGesture(
        tester.getCenter(find.byKey(const ValueKey('activity-channel-c1'))),
      );
      await touch.cancel();
      expect(await rig.watch(seconds: 1), [moved]);
    });
  }

  for (final width in [390.0, 1440.0]) {
    testWidgets('${width.toInt()}px an unread row read elsewhere while the '
        'list is closed, then unread again, moves to the top', (tester) async {
      final rig = _Rig(tester, width: width);
      await rig.mount();
      rig.w
        ..section = 'saved'
        ..notifyListeners();
      await rig.frames();
      await tester.pumpAndSettle();
      // c2 (unread) is read on another device, then gets a new message.
      await rig.push('read_state:updated', {
        'serverId': 's1',
        'scopeId': 'c2',
        'maxReadSeq': 30,
        'readStateVersion': 2,
      });
      await rig.frames();
      await rig.live('c2', 31, minute: 5);
      expect(rig.order(), isEmpty);
      // What the server now lists.
      rig.served = [
        {
          ..._channel('c2', 31, 10, unread: 1),
          'lastMessageAt': _at(10, 5),
          'readState': _readState('c2', 31, 1),
        },
        ..._rows().where((row) => row['channelId'] != 'c2'),
      ];
      rig.w
        ..section = 'activity'
        ..notifyListeners();
      await rig.frames();
      await tester.pumpAndSettle();
      expect((await rig.watch()).last, [
        'channel-c2',
        'channel-c1',
        'thread-t1',
        'thread-t2',
        'channel-c3',
      ]);
    });
  }

  // The shared store reads the first page only (`_firstPageLimit`, 30 rows)
  // while the list reads fifty, so a read of a row past the store's page
  // reaches no window it accepts: the read ledger is the only source that
  // holds it, as Web takes every row's read seq from the ledger
  // (store/inboxRowReadSeq.ts `takeLedgerReadEvents`, folded before every
  // answer merge). At 390px the list stays mounted under Saved, so its own
  // fifty rows still carry c2; at 1440px nothing but the ledger does.
  for (final width in [390.0, 1440.0]) {
    testWidgets('${width.toInt()}px a row past the shared window\'s first '
        'page, read elsewhere while the list is closed, then unread again, '
        'moves to the top', (tester) async {
      final rig = _Rig(tester, width: width, rows: _pagedRows);
      await rig.mount();
      // The list holds c2; the store's first page ends thirty rows above it.
      expect(rig.order().first, 'channel-x0');
      rig.w
        ..section = 'saved'
        ..notifyListeners();
      await rig.frames();
      await tester.pumpAndSettle();
      // The store re-reads its own first page, which ends above c2.
      await rig.push('rooms:joined', {});
      await rig.frames();
      await tester.pumpAndSettle();
      // c2 (unread) is read on another device. No window the store accepts
      // lists c2, so only the read ledger knows.
      await rig.push('read_state:updated', {
        'serverId': 's1',
        'scopeId': 'c2',
        'maxReadSeq': 30,
        'readStateVersion': 2,
      });
      await rig.frames();
      await rig.live('c2', 31, minute: 5);
      // What the server now lists: c2's new message is the newest activity.
      rig.served = [
        {
          ..._channel('c2', 31, 10, unread: 1),
          'lastMessageAt': _at(10, 5),
          'readState': _readState('c2', 31, 1),
        },
        ...rig.served.where((row) => row['channelId'] != 'c2'),
      ];
      rig.w
        ..section = 'activity'
        ..notifyListeners();
      await rig.frames();
      await tester.pumpAndSettle();
      expect((await rig.watch()).last.first, 'channel-c2');
    });
  }

  // A read ledger cursor past the row it is compared with does not make the
  // row read: these are the three rows where it proves nothing, each of which
  // the order must leave where the reader left it.
  testWidgets('1440px a row the server still lists unread at the ledger\'s '
      'cursor stays in place', (tester) async {
    final rig = _Rig(tester, width: 1440, rows: _ledgerRows);
    await rig.mount();
    expect(rig.order(), ['channel-c1', 'channel-c2']);
    // A second message in c2: it stays in place (#396).
    await rig.live('c2', 31, minute: 5);
    expect((await rig.watch()).last, ['channel-c1', 'channel-c2']);
    // The server lists c2 unread at that message with a cursor through it:
    // read on another device, the count not projected yet, and the answer's
    // own version owns the cursor (activityUnreadCountOwnsCursor).
    rig.served = [
      _ledgerRows()[0],
      _withReadState(
        {..._channel('c2', 31, 10, unread: 1), 'lastMessageAt': _at(10, 5)},
        read: 31,
        frontier: 31,
        version: 2,
      ),
    ];
    await rig.push('rooms:joined', {});
    await rig.settle();
    await rig.push('read_state:updated', {
      'serverId': 's1',
      'scopeId': 'c2',
      'maxReadSeq': 31,
      'readStateVersion': 2,
      'unreadCount': 1,
    });
    expect((await rig.watch()).last, ['channel-c1', 'channel-c2']);
  });

  testWidgets('1440px a joint conversation, whose seqs are this server\'s '
      'display domain, takes no cursor', (tester) async {
    final rig = _Rig(tester, width: 1440, rows: _jointRows);
    await rig.mount();
    expect(rig.order(), ['channel-c1', 'channel-j1']);
    // The canonical storage server read it through 500; the row displays 10.
    await rig.push('read_state:updated', {
      'serverId': 's1',
      'scopeId': 'j1',
      'maxReadSeq': 500,
      'readStateVersion': 2,
      'unreadCount': 1,
    });
    await rig.frames();
    // A second unread message in it, display seq 11.
    await rig.live('j1', 11, minute: 5);
    rig.served = [
      _ledgerRows()[0],
      _joint(
        {..._channel('j1', 11, 10, unread: 2), 'lastMessageAt': _at(10, 5)},
        read: 500,
        frontier: 502,
      ),
    ];
    await rig.push('rooms:joined', {});
    expect((await rig.watch()).last, ['channel-c1', 'channel-j1']);
  });

  testWidgets('1440px a partial read short of the row\'s read-state frontier '
      'moves nothing', (tester) async {
    final rig = _Rig(tester, width: 1440, rows: _partialReadRows);
    await rig.mount();
    expect(rig.order(), ['channel-c1', 'channel-c2']);
    // Read through 30: the reply at 31 is still unread.
    await rig.push('read_state:updated', {
      'serverId': 's1',
      'scopeId': 'c2',
      'maxReadSeq': 30,
      'readStateVersion': 2,
      'unreadCount': 1,
    });
    await rig.frames();
    await rig.live('c2', 32, minute: 5);
    rig.served = [
      _ledgerRows()[0],
      _withReadState(
        {..._channel('c2', 32, 10, unread: 2), 'lastMessageAt': _at(10, 5)},
        read: 30,
        frontier: 32,
        version: 2,
      ),
    ];
    await rig.push('rooms:joined', {});
    expect((await rig.watch()).last, ['channel-c1', 'channel-c2']);
  });

  for (final width in [390.0, 1440.0]) {
    testWidgets('${width.toInt()}px under the Unread filter, a row read '
        'elsewhere stays read across a stale rebuild, then moves when it is '
        'unread again', (tester) async {
      final rig = _Rig(tester, width: width);
      await rig.mount();
      await tester.tap(find.byKey(const ValueKey('inbox-filter-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Unread').last);
      await rig.frames();
      await tester.pumpAndSettle();
      // A touch on the list holds moves; the list keeps its stale rows.
      final touch = await tester.startGesture(
        tester.getCenter(find.byKey(const ValueKey('activity-thread-t1'))),
      );
      await touch.cancel();
      await tester.pump(const Duration(milliseconds: 50));
      // c2 is read on another device; the server lists it read.
      rig.served = [
        for (final row in _rows())
          row['channelId'] == 'c2' ? _channel('c2', 30, 7) : row,
      ];
      await rig.push('rooms:joined', {});
      // The hold settles; another row's message rebuilds the list's stale
      // rows, c2 still unread among them.
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      await rig.live('t1', 41, minute: 4);
      await rig.live('c2', 31, minute: 5);
      rig.served = [
        {..._channel('c2', 31, 10, unread: 1), 'lastMessageAt': _at(10, 5)},
        ..._rows().where((row) => row['channelId'] != 'c2'),
      ];
      await rig.push('rooms:joined', {});
      expect((await rig.watch(seconds: 3)).last.first, 'channel-c2');
    });
  }

  for (final width in [390.0, 1440.0]) {
    testWidgets('${width.toInt()}px at the top, a row that moves with no input '
        'grows into place', (tester) async {
      final rig = _Rig(tester, width: width);
      await rig.mount();
      int growing(String key) => find
          .ancestor(
            of: find.byKey(ValueKey('activity-$key')),
            matching: find.byType(SizeTransition),
          )
          .evaluate()
          .length;
      final still = growing('channel-c1');
      await rig.live('c3', 11, minute: 1);
      expect(rig.order().first, 'channel-c3');
      expect(growing('channel-c3'), still + 1);
      await tester.pumpAndSettle();
      expect(rig.order().first, 'channel-c3');
    });
  }

  // The pill counts every row that lands above the row the reader holds, not
  // only the rows above the previous first row.
  testWidgets('away from the top, a row that turns unread with an earlier '
      'time than the rows that moved before it is counted', (tester) async {
    final rig = _Rig(tester, width: 1440, rows: _longRows);
    await rig.mount();
    await rig.scrollAway();
    final held = rig.visible();
    await rig.live('x28', 129, minute: 2);
    await rig.live('x29', 130, minute: 3);
    await rig.settle();
    expect(find.text('2 new updates'), findsOneWidget);
    await rig.live('x27', 128, minute: 1);
    await rig.settle();
    expect(rig.visible(), held);
    expect(find.text('3 new updates'), findsOneWidget);
    await tester.tap(find.byType(RaftNewUpdatesButton));
    await tester.pumpAndSettle();
    expect(rig.order().take(4), [
      'channel-x29',
      'channel-x28',
      'channel-x27',
      'channel-x0',
    ]);
  });

  testWidgets('away from the top, a refetch that surfaces a row at the same '
      'time as the first row is counted', (tester) async {
    final rig = _Rig(tester, width: 1440, rows: _longRows);
    await rig.mount();
    await rig.scrollAway();
    final held = rig.visible();
    await rig.live('x29', 130, minute: 1);
    await rig.settle();
    expect(find.text('1 new update'), findsOneWidget);
    Map<String, dynamic> surfaced(Map<String, dynamic> row) {
      final id = row['channelId'] as String;
      final seq = int.parse(row['latestActivitySeq'] as String) + 1;
      return {..._channel(id, seq, 10, unread: 1), 'lastMessageAt': _at(10, 1)};
    }

    final rows = _longRows();
    rig.served = [
      surfaced(rows[29]),
      surfaced(rows[27]),
      for (final row in rows)
        if (row != rows[29] && row != rows[27]) row,
    ];
    await rig.push('rooms:joined', {});
    await rig.settle();
    expect(rig.visible(), held);
    expect(find.text('2 new updates'), findsOneWidget);
    await tester.tap(find.byType(RaftNewUpdatesButton));
    await tester.pumpAndSettle();
    expect(rig.order().take(3).toSet(), {
      'channel-x29',
      'channel-x27',
      'channel-x0',
    });
  });

  testWidgets('away from the top, a row that turns unread below the first row '
      'but above the reader is counted', (tester) async {
    final rig = _Rig(tester, width: 1440, rows: _longRows);
    await rig.mount();
    await rig.live('x0', 101, minute: 5);
    await rig.settle();
    await rig.scrollAway();
    final held = rig.visible();
    expect(held.keys, isNot(contains('channel-x1')));
    await rig.live('x28', 129, minute: 1);
    await rig.settle();
    expect(rig.visible(), held);
    expect(find.text('1 new update'), findsOneWidget);
    await tester.tap(find.byType(RaftNewUpdatesButton));
    await tester.pumpAndSettle();
    expect(rig.order().take(3), ['channel-x0', 'channel-x28', 'channel-x1']);
  });
}
