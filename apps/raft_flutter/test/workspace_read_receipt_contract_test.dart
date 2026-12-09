import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/user_activity.dart';
import 'package:raft_flutter/data/workspace_cache.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/data/workspace_message_windows.dart';
import 'package:raft_flutter/features/sidebar_thread_unread.dart';
import 'package:raft_flutter/features/task_surface_controller.dart';

RaftChannel _channel(String id) =>
    RaftChannel({'id': id, 'name': id, 'serverId': 's1', 'joined': true});

Map<String, dynamic> _row(String id, Object seq) => {
  'id': id,
  'channelId': 'c1',
  'serverId': 's1',
  'seq': seq,
  'senderId': 'bob',
  'senderType': 'user',
  'content': 'Public fixture $id',
  'createdAt': '2026-10-10T00:00:00Z',
};

class _Cache implements WorkspaceCache {
  final writes = <(String, String, String, dynamic)>[];
  @override
  Future<dynamic> read(o, p, s, String kind, String id) async => null;
  @override
  Future<void> write(o, p, s, String kind, String id, value) async {
    writes.add((p, s, kind, value));
  }

  @override
  Future<void> revokeChannel(o, p, s, String id) async {}
  @override
  Future<void> revokeServer(o, p, s) async {}
  @override
  Future<void> clearAccount(o, p) async {}
  @override
  Future<List<Map<String, dynamic>>> readTranslations(o, p, s) async => [];
  @override
  Future<void> writeTranslations(o, p, s, entries) async {}
  @override
  Future<void> close() async {}
}

class _Client extends RaftClient {
  _Client()
    : super(
        origin: 'https://example.invalid',
        sessionStore: MemorySessionStore(),
      ) {
    user = RaftRecord({'id': 'alice'});
    selectServer('s1');
  }
  final bus = StreamController<RaftEvent>.broadcast(sync: true);
  final calls = <String>[];
  final bodies = <dynamic>[];
  final countersAtPost = <int>[];
  int Function()? counter;
  Completer<dynamic>? pendingRead;
  Completer<Map<String, dynamic>>? pendingPage;
  bool failRead = false;
  bool failReadAll = false;
  int readVersion = 1;
  dynamic unreadValue = {
    'channels': {'c1': 7},
  };
  Map<String, dynamic>? unreadAnswer;
  Map<String, dynamic>? channelDetail;
  List<Map<String, dynamic>> rows = [_row('m5', '5')];
  Future<void>? _closing;
  @override
  Stream<RaftEvent> get events => bus.stream;
  @override
  void connect() {}
  @override
  void joinChannel(String id) {}
  @override
  Future<dynamic> get(String path, {Map<String, dynamic>? query}) async {
    calls.add('GET:$path');
    return switch (path) {
      '/channels/unread' => unreadValue,
      '/channels/c1' when channelDetail != null => channelDetail,
      _ => <String, dynamic>{},
    };
  }

  @override
  Future<Map<String, dynamic>> messagePage(
    String id, {
    int limit = 50,
    BigInt? before,
    BigInt? after,
  }) async {
    calls.add('PAGE:$id');
    if (pendingPage != null) return pendingPage!.future;
    return {'messages': rows, 'threadSummariesByParentMessageId': {}};
  }

  @override
  Future<dynamic> request(
    String method,
    String path, {
    dynamic data,
    Map<String, dynamic>? query,
    bool authorized = true,
    bool retried = false,
    UploadCancellation? cancellation,
    void Function(int, int)? onSendProgress,
    Map<String, dynamic>? headers,
    bool acceptServerExit = false,
    Duration? receiveTimeout,
  }) {
    if (method == 'POST' && path.endsWith('/read-all')) {
      calls.add('POST:$path');
      if (failReadAll) {
        return Future.error(
          const RaftApiException('fixture read all failed', status: 500),
        );
      }
      return Future.value({'ok': true, 'seq': 5, 'readStateVersion': 1});
    }
    return super.request(
      method,
      path,
      data: data,
      query: query,
      authorized: authorized,
      retried: retried,
      cancellation: cancellation,
      onSendProgress: onSendProgress,
      headers: headers,
      acceptServerExit: acceptServerExit,
      receiveTimeout: receiveTimeout,
    );
  }

  @override
  Future<dynamic> post(String path, {dynamic data}) async {
    calls.add('POST:$path');
    if (path.endsWith('/read')) {
      bodies.add(data);
      countersAtPost.add(counter?.call() ?? -1);
      if (pendingRead != null) return pendingRead!.future;
      if (failRead) {
        throw const RaftApiException('fixture read failed', status: 500);
      }
      return {
        'maxReadSeq': int.parse('${data['seq']}'),
        'readStateVersion': readVersion,
      };
    }
    if (path.endsWith('/unread')) return unreadAnswer;
    return {};
  }

  @override
  Future<void> dispose() => _closing ??= _close();
  Future<void> _close() async {
    await bus.close();
    await super.dispose();
  }

  int get reads => bodies.length;
}

class _Workspace extends WorkspaceController {
  _Workspace(
    super.client, {
    required super.cache,
    super.presentationSource,
    super.mobileNavigation,
    super.ownsClient = false,
  });
  int notifications = 0, refreshes = 0, markEntrypoints = 0;
  bool closed = false;
  Future<void>? lastReconcile, lastMarkRead;
  @override
  void notifyListeners() {
    notifications++;
    super.notifyListeners();
  }

  @override
  Future<void> refreshUnread() {
    refreshes++;
    return lastReconcile = super.refreshUnread();
  }

  @override
  Future<void> markRead(String id) {
    markEntrypoints++;
    return lastMarkRead = super.markRead(id);
  }

  @override
  Future<void> prefetchLikelyChannels({int limit = 6}) async {}
  @override
  void dispose() {
    if (closed) return;
    closed = true;
    super.dispose();
  }
}

class _Fixture {
  _Fixture({bool mobile = true, Object seq = '5', bool ownsClient = false}) {
    root = make(mobile: mobile, ownsClient: ownsClient);
    root.messageDomain.ledger.ingest([
      _row('m5', seq),
      _row('retained-but-hidden', 99),
    ], expectedGeneration: root.messageDomain.ledger.generation);
    root.messageDomain.visibleIds['c1'] = {'m5'};
    root.conversationReads.unread = {'c1': 3};
    root.conversationReads.mentions = {'c1'};
    root.conversationReads.newFlags = {'c1'};
    root.conversationReads.latestActivity['c1'] = BigInt.from(5);
    client.counter = () => root.conversationReads.readPosts['c1'] ?? 0;
    addTearDown(() async {
      for (final page in pages.reversed) {
        if (!page.closed) await page.flushCache();
        page.dispose();
      }
      await client.dispose();
    });
  }
  final client = _Client(), cache = _Cache();
  final pages = <_Workspace>[];
  late final _Workspace root;
  _Workspace make({
    WorkspaceController? source,
    bool mobile = true,
    bool ownsClient = false,
  }) {
    final w = _Workspace(
      client,
      cache: cache,
      presentationSource: source,
      mobileNavigation: mobile,
      ownsClient: ownsClient,
    );
    pages.add(w);
    w.server = RaftRecord({'id': 's1', 'role': 'owner'});
    w.channels = [_channel('c1'), _channel('c2')];
    w.channel = w.channels.first;
    if (source == null) w.messageDomain.ledger.switchServer('s1');
    w.section = 'chat';
    w.notifications = 0;
    return w;
  }

  void leave() {
    root.channel = root.channels.last;
    root.section = 'chat';
    root.messageWindows.channelGeneration++;
  }

  void readState(int version, {bool bulk = false}) {
    final scope = {
      'scopeId': 'c1',
      'maxReadSeq': 5,
      'readStateVersion': version,
      'markedUnread': true,
    };
    client.bus.add(
      RaftEvent(bulk ? 'read_state:updated_bulk' : 'read_state:updated', {
        'serverId': 's1',
        if (bulk) 'scopes': [scope] else ...scope,
      }),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(RaftUserActivity.forget);
  tearDown(() {
    RaftUserActivity.forget();
    RaftUserActivity.clock = DateTime.now;
  });

  for (final boundary in [
    'disk-only',
    'layout-hidden',
    'tab-hidden',
    'background',
    'outside-scope',
    'context',
  ]) {
    test('B1 $boundary never posts or implicitly clears unread', () async {
      final f = _Fixture(), w = f.root;
      var id = 'c1';
      switch (boundary) {
        case 'disk-only':
          w.messageWindows.setDiskOnly(liveWindowWrite, 'c1', true);
        case 'layout-hidden':
          w.setConversationPresentation(Object(), main: false, thread: true);
        case 'tab-hidden':
          w.setChatTabPresentation(Object(), false);
        case 'background':
          w.setForeground(false);
        case 'outside-scope':
          id = 'c2';
        case 'context':
          w.messageDomain.state.hasNewer = true;
      }
      await w.markRead(id);
      await w.flushCache();
      expect(f.client.reads, 0);
      expect(w.conversationReads.readPosts, isEmpty);
      expect(w.conversationReads.unread['c1'], 3);
      expect(w.conversationReads.mentions, {'c1'});
      expect(w.conversationReads.newFlags, {'c1'});
      expect(f.cache.writes, isEmpty);
      expect(w.notifications, 0);
    });
  }

  for (final seq in <Object>[5, '5']) {
    test(
      'B2 counter precedes POST and the visible wire seq keeps its ${seq.runtimeType}',
      () async {
        final f = _Fixture(seq: seq), w = f.root;
        f.client.pendingRead = Completer<dynamic>();
        final read = w.markRead('c1');
        expect(f.client.reads, 1);
        expect(f.client.countersAtPost, [1]);
        expect(f.client.bodies.single, {'seq': seq});
        expect(f.client.bodies.single['seq'].runtimeType, seq.runtimeType);
        expect(w.conversationReads.unread['c1'], 3);
        expect(w.notifications, 0);
        f.client.pendingRead!.complete({
          'maxReadSeq': 5,
          'readStateVersion': 1,
        });
        await read;
        expect(w.conversationReads.readPosts['c1'], 1);
        expect(f.client.reads, 1);
      },
    );
  }

  test('B2 an empty visible window has no receipt despite held rows', () async {
    final f = _Fixture(), w = f.root;
    w.messageDomain.visibleIds['c1'] = {};
    await w.markRead('c1');
    expect(f.client.reads, 0);
    expect(w.conversationReads.unread['c1'], 3);
    expect(w.conversationReads.readPosts, isEmpty);
  });

  test('B3 current ACK clears all indicators and persists frontier before unread once', () async {
    final f = _Fixture(), w = f.root;
    await w.markRead('c1');
    await w.flushCache();
    expect(w.conversationReads.unread['c1'], 0);
    expect(w.conversationReads.mentions, isEmpty);
    expect(w.conversationReads.newFlags, isEmpty);
    expect(w.readState.state('s1', 'alice', 'c1')?['maxReadSeq'], 5);
    expect(w.notifications, 1);
    expect(w.refreshes, 0);
    expect(f.cache.writes.map((e) => e.$3), ['read-frontiers', 'unread']);
    expect(
      f.cache.writes.every((e) => e.$1 == 'alice' && e.$2 == 's1'),
      isTrue,
    );
  });

  test('B3 a malformed current ACK retains the existing clear-without-frontier behavior', () async {
    final f = _Fixture(), w = f.root;
    f.client.pendingRead = Completer<dynamic>();
    final read = w.markRead('c1');
    f.client.pendingRead!.complete({'maxReadSeq': '5', 'readStateVersion': 1});
    await read;
    await w.flushCache();
    expect(w.readState.state('s1', 'alice', 'c1'), isNull);
    expect(w.conversationReads.unread['c1'], 0);
    expect(w.conversationReads.mentions, isEmpty);
    expect(w.conversationReads.newFlags, isEmpty);
    expect(w.notifications, 1);
    expect(w.refreshes, 0);
    f.client.pendingRead = null;
    await w.markRead('c1');
    expect(f.client.reads, 2);
  });

  test('a failed conversation read-all cannot reuse a pre-mark ACK', () async {
    final f = _Fixture(ownsClient: true), w = f.root;
    await w.markRead('c1');
    SidebarRowReads.of(w, w.channel!);
    f.readState(2);
    expect(w.conversationReads.marks.contains('c1'), isTrue);
    f.client.failReadAll = true;
    await expectLater(
      w.conversationReads.markAllRead('c1'),
      throwsA(isA<RaftApiException>().having((e) => e.status, 'status', 500)),
    );
    expect(f.client.calls, contains('POST:/channels/c1/read-all'));
    expect(w.conversationReads.marks.contains('c1'), isFalse);
    await w.markRead('c1');
    expect(f.client.reads, 2);
  });

  test('a failed Activity bulk read-all cannot reuse a pre-mark ACK', () async {
    final f = _Fixture(ownsClient: true), w = f.root;
    await w.markRead('c1');
    SidebarRowReads.of(w, w.channel!);
    f.readState(2, bulk: true);
    expect(w.conversationReads.marks.contains('c1'), isTrue);

    const path = '/channels/inbox/read-all';
    f.client.failReadAll = true;
    // The Activity command clears the marks before this request.
    w.conversationReads.writeGoingOut(path);
    await expectLater(
      w.command('POST', path),
      throwsA(isA<RaftApiException>().having((e) => e.status, 'status', 500)),
    );
    expect(f.client.calls, contains('POST:$path'));
    expect(w.conversationReads.marks.contains('c1'), isFalse);
    await w.markRead('c1');
    expect(f.client.reads, 2);
  });

  for (final echo in [false, true]) {
    test(
      'the task discussion does not persist the shared workspace for a ${echo ? 'socket echo' : 'fresh read update'}',
      () async {
        final f = _Fixture(ownsClient: true), w = f.root;
        w.conversationReads.unread['c2'] = 4;
        w.readState.consumeUpdate(
          {
            'scopeId': 'c2',
            'serverId': 's1',
            'maxReadSeq': 2,
            'readStateVersion': 3,
          },
          serverId: 's1',
          principalId: 'alice',
        );
        await w.markRead('c1');
        await w.flushCache();
        final priorWrites = f.cache.writes.length;

        final task = TaskSurfaceController(
          parent: w,
          row: {
            'id': 'task-1',
            'taskNumber': 1,
            'channelId': 'c1',
            'messageId': 'm5',
            'status': 'todo',
            'title': 'Shared cache fixture',
          },
          valid: () => true,
        );
        addTearDown(task.dispose);
        task.openDiscussion();
        final discussion = task.discussion!;
        f.readState(echo ? 1 : 2, bulk: echo);
        await Future.wait([w.flushCache(), discussion.flushCache()]);

        expect(discussion.conversationReads.marks.contains('c1'), isTrue);
        expect(
          f.cache.writes
              .skip(priorWrites)
              .where(
                (write) =>
                    const {'read-frontiers', 'unread'}.contains(write.$3),
              )
              .map((write) => write.$3),
          echo ? isEmpty : ['read-frontiers', 'unread'],
        );
        final frontiers =
            f.cache.writes.lastWhere((write) => write.$3 == 'read-frontiers').$4
                as List;
        expect(frontiers.map((row) => (row as Map)['scopeId']), contains('c2'));
        expect(
          f.cache.writes.lastWhere((write) => write.$3 == 'unread').$4['c2'],
          4,
        );
      },
    );
  }

  test('a delayed pre-mark read ACK cannot suppress a later read', () async {
    final f = _Fixture(ownsClient: true), w = f.root;
    final receipt = Completer<dynamic>();
    f.client.pendingRead = receipt;
    final pending = w.markRead('c1');
    f.readState(2);
    expect(w.conversationReads.marks.contains('c1'), isTrue);

    f.client.failReadAll = true;
    await expectLater(
      w.conversationReads.markAllRead('c1'),
      throwsA(isA<RaftApiException>().having((e) => e.status, 'status', 500)),
    );
    expect(w.conversationReads.marks.contains('c1'), isFalse);
    receipt.complete({'maxReadSeq': 5, 'readStateVersion': 1});
    await pending;
    expect(w.readState.state('s1', 'alice', 'c1')?['readStateVersion'], 2);
    f.client
      ..pendingRead = null
      ..readVersion = 3;
    await w.markRead('c1');
    expect(f.client.reads, 2);
  });

  for (final source in ['Activity', 'detail', 'unread summary']) {
    test('$source mark retires its ACK before an absent summary', () async {
      final f = _Fixture(ownsClient: true), w = f.root;
      await w.markRead('c1');
      await w.markRead('c1');
      expect(f.client.reads, 1);
      const marked = {
        'kind': 'present',
        'maxReadSeq': '5',
        'readStateVersion': 2,
        'markedUnread': true,
      };
      switch (source) {
        case 'Activity':
          w.conversationReads.projectActivityReadState({
            'kind': 'channel',
            'channelId': 'c1',
            'readState': marked,
          });
        case 'detail':
          f.client.channelDetail = {
            ...f.root.channel!.json,
            'readState': marked,
          };
          await w.refreshChannel('c1');
        case 'unread summary':
          f.client.unreadValue = {
            'channels': {
              'c1': {'unreadCount': 0, 'readState': marked},
            },
          };
          await w.refreshUnread();
      }
      expect(w.conversationReads.marks.contains('c1'), isTrue);
      f.client.unreadValue = {
        'channels': {
          'c1': {
            'unreadCount': 0,
            'readState': {'kind': 'absent'},
          },
        },
      };
      await w.refreshUnread();
      expect(w.conversationReads.marks.contains('c1'), isFalse);
      f.client.readVersion = 3;
      await w.markRead('c1');
      expect(f.client.reads, 2);
    });
  }

  test(
    'a session with no sidebar or Activity accepts a realtime mark',
    () async {
      final f = _Fixture(ownsClient: true), w = f.root;
      await w.markRead('c1');
      f.readState(2);
      final visible = w.conversationReads.marks.contains('c1');
      await w.markRead('c1');
      expect(f.client.reads, 2);
      expect(visible, isTrue);
    },
  );

  test(
    'superseded, corrupt, and revoked realtime marks cannot retire an ACK',
    () async {
      final f = _Fixture(ownsClient: true), w = f.root;
      f.client.readVersion = 10;
      await w.markRead('c1');
      f.readState(9);
      f.client.bus.add(
        const RaftEvent('read_state:updated_bulk', {
          'serverId': 's1',
          'scopes': [
            {
              'scopeId': 'c1',
              'maxReadSeq': '5',
              'readStateVersion': 11,
              'markedUnread': true,
            },
          ],
        }),
      );
      expect(w.conversationReads.marks.contains('c1'), isFalse);
      await w.markRead('c1');
      expect(f.client.reads, 1);
      w.sessionScope.revokeChannel('c1');
      f.readState(12, bulk: true);
      expect(w.conversationReads.marks.contains('c1'), isFalse);
    },
  );

  for (final fullRead in [false, true]) {
    test(
      'a confirmed ${fullRead ? 'read-all' : 'visible read'} suppresses a later equal POST, then a newer unread mark requires it',
      () async {
        final f = _Fixture(ownsClient: true), w = f.root;
        if (fullRead) {
          await w.conversationReads.markAllRead('c1');
          expect(f.client.calls, contains('POST:/channels/c1/read-all'));
        } else {
          await w.markRead('c1');
        }
        final before = f.client.reads;
        expect(w.readState.state('s1', 'alice', 'c1')?['maxReadSeq'], 5);

        await w.markRead('c1');
        expect(f.client.reads, before);
        f.client.bus.add(
          const RaftEvent('read_state:updated', {
            'serverId': 's1',
            'scopeId': 'c1',
            'maxReadSeq': 5,
            'readStateVersion': 2,
            'markedUnread': true,
          }),
        );
        expect(w.conversationReads.marks.contains('c1'), isTrue);
        f.client.failRead = true;
        await w.markRead('c1');
        expect(f.client.reads, before + 1);
        expect(w.conversationReads.marks.contains('c1'), isFalse);
        f.client
          ..failRead = false
          ..readVersion = 3;
        await w.markRead('c1');
        expect(f.client.reads, before + 2);
      },
    );
  }

  test(
    'a repeat of the acknowledged cursor still retries a higher pending read',
    () async {
      final f = _Fixture(), w = f.root;
      await w.markRead('c1');
      w.messageDomain.ledger.ingest([
        _row('m6', '6'),
      ], expectedGeneration: w.messageDomain.ledger.generation);
      w.messageDomain.visibleIds['c1'] = {'m5', 'm6'};
      f.client.failRead = true;
      await w.markRead('c1');
      expect(w.conversationReads.queue.pending('c1')?.seq, BigInt.from(6));

      f.client
        ..failRead = false
        ..readVersion = 2;
      w.messageDomain.visibleIds['c1'] = {'m5'};
      await w.markRead('c1');
      expect(f.client.bodies, [
        {'seq': '5'},
        {'seq': '6'},
        {'seq': '6'},
      ]);
      expect(w.readState.state('s1', 'alice', 'c1')?['maxReadSeq'], 6);
    },
  );

  test('an omitted unread-summary row cannot resurrect a superseded Mark as Unread receipt', () async {
    final f = _Fixture(ownsClient: true), w = f.root;
    f.client.unreadAnswer = {
      'unreadCount': 3,
      'readStateVersion': 5,
      'maxReadSeq': 2,
    };
    f.client.unreadValue = {'channels': {}};
    f.client.bus.add(
      RaftEvent('message:new', {..._row('m5-c2', 5), 'channelId': 'c2'}),
    );
    await w.conversationReads.markUnreadWithProjection('c2');
    expect(f.client.calls, contains('POST:/channels/c2/unread'));
    expect(w.conversationReads.unread['c2'], 3);
    expect(w.readState.state('s1', 'alice', 'c2')?['readStateVersion'], 5);
    expect(w.conversationReads.queue.receipt('c2')?.version, 5);

    f.client.bus.add(
      const RaftEvent('read_state:updated', {
        'serverId': 's1',
        'scopeId': 'c2',
        'maxReadSeq': 5,
        'readStateVersion': 6,
      }),
    );
    expect(w.readState.state('s1', 'alice', 'c2')?['readStateVersion'], 6);
    // The mark response has no activity bound. The later cursor cannot
    // establish that it covers all three messages in that response.
    expect(w.conversationReads.unread['c2'], 3);
    await w.refreshUnread();
    expect(w.conversationReads.queue.receipt('c2'), isNull);
    expect(w.conversationReads.unread['c2'] ?? 0, 0);
  });

  test('B4 an ACK after leaving clears only the covered old scope', () async {
    final f = _Fixture(), w = f.root;
    // This case's held scope ends at the receipt, unlike the hidden row in B2.
    w.messageDomain.ledger.revokeChannel('c1');
    w.messageDomain.ledger.ingest([
      _row('m5', 5),
    ], expectedGeneration: w.messageDomain.ledger.generation);
    f.client.pendingRead = Completer<dynamic>();
    final read = w.markRead('c1');
    f.leave();
    w.conversationReads.unread['c2'] = 9;
    f.client.pendingRead!.complete({'maxReadSeq': 5, 'readStateVersion': 2});
    await read;
    await w.flushCache();
    expect(w.conversationReads.unread, {'c1': 0, 'c2': 9});
    expect(w.conversationReads.mentions, isEmpty);
    expect(w.readState.state('s1', 'alice', 'c1')?['maxReadSeq'], 5);
    expect(w.refreshes, 0);
    expect(w.notifications, 1);
  });

  test(
    'B4 a later message survives the old ACK and requests one reconcile',
    () async {
      final f = _Fixture(), w = f.root;
      w.messageDomain.ledger.revokeChannel('c1');
      w.messageDomain.ledger.ingest([
        _row('m5', 5),
      ], expectedGeneration: w.messageDomain.ledger.generation);
      f.client.pendingRead = Completer<dynamic>();
      final read = w.markRead('c1');
      f.leave();
      w.messageDomain.ledger.ingest([
        _row('m6', 6),
      ], expectedGeneration: w.messageDomain.ledger.generation);
      w.conversationReads.latestActivity['c1'] = BigInt.from(6);
      // The live arrival past the read cursor lifts the 30 s floor.
      w.conversationReads.queue.forgetSuppressionIfNewer('c1', BigInt.from(6));
      f.client.unreadValue = {
        'channels': {'c1': 1},
      };
      f.client.pendingRead!.complete({'maxReadSeq': 5, 'readStateVersion': 2});
      await read;
      await w.lastReconcile;
      expect(w.conversationReads.unread['c1'], 1);
      expect(w.readState.state('s1', 'alice', 'c1')?['maxReadSeq'], 5);
      expect(w.refreshes, 1);
      expect(
        f.client.calls.where((c) => c == 'GET:/channels/unread'),
        hasLength(1),
      );
    },
  );

  for (final fence in ['account', 'server', 'generation', 'revocation']) {
    test('B5 late ACK is fenced by $fence', () async {
      final f = _Fixture(), w = f.root;
      f.client.pendingRead = Completer<dynamic>();
      final read = w.markRead('c1');
      switch (fence) {
        case 'account':
          f.client.user = RaftRecord({'id': 'carol'});
        case 'server':
          f.client.selectServer('s2');
        case 'generation':
          w.messageDomain.ledger.switchServer('s2');
        case 'revocation':
          w.sessionScope.revokeChannel('c1');
      }
      await w.flushCache();
      final writes = f.cache.writes.length, notifications = w.notifications;
      f.client.pendingRead!.complete({'maxReadSeq': 5, 'readStateVersion': 7});
      await read;
      await w.flushCache();
      expect(w.readState.state('s1', 'alice', 'c1'), isNull);
      expect(w.readState.state('s2', 'alice', 'c1'), isNull);
      expect(w.readState.state('s1', 'carol', 'c1'), isNull);
      expect(f.cache.writes.length, writes);
      expect(w.notifications, notifications);
      expect(w.refreshes, 0);
      expect(f.client.reads, 1);
    });
  }

  test('B5 failed POST clears locally, keeps the cursor and retries on the next refresh', () async {
    final f = _Fixture(), w = f.root;
    f.client.failRead = true;
    await w.markRead('c1');
    expect(f.client.countersAtPost, [1]);
    expect(f.client.reads, 1);
    expect(w.conversationReads.readPosts['c1'], 1);
    expect(w.refreshes, 0);
    expect(w.conversationReads.unread['c1'], 0);
    expect(w.readState.state('s1', 'alice', 'c1'), isNull);
    expect(w.conversationReads.queue.pending('c1')?.seq, BigInt.from(5));
  });

  test('B5 failed POST after disposal cannot reconcile', () async {
    final f = _Fixture(), w = f.root;
    f.client.pendingRead = Completer<dynamic>();
    final read = w.markRead('c1');
    w.dispose();
    f.client.pendingRead!.completeError(
      const RaftApiException('fixture', status: 500),
    );
    await read;
    expect(w.refreshes, 0);
    expect(f.client.reads, 1);
  });

  for (final policy in [
    'phone-bottom',
    'phone-away',
    'desktop-idle',
    'desktop-recent',
  ]) {
    test('B6 live arrival honors $policy timeline policy', () async {
      final phone = policy.startsWith('phone');
      debugDefaultTargetPlatformOverride = phone
          ? TargetPlatform.android
          : TargetPlatform.linux;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final f = _Fixture(mobile: phone), w = f.root;
      w.conversationReads.setTimelineAtBottom('c1', policy != 'phone-away');
      if (policy == 'desktop-recent') RaftUserActivity.mark();
      f.client.bus.add(RaftEvent('message:new', _row('m6', 6)));
      await w.lastMarkRead;
      final autoRead = policy == 'phone-bottom' || policy == 'desktop-recent';
      expect(f.client.reads, autoRead ? 1 : 0);
      expect(w.conversationReads.unread['c1'], autoRead ? 0 : 4);
      expect(
        w.conversationReads.scrolledAway.away('c1'),
        policy == 'phone-away',
      );
    });
  }

  test(
    'B7 invalid read-all facts and identities preserve projection and disk',
    () async {
      final f = _Fixture(), w = f.root;
      for (final receipt in <dynamic>[
        null,
        [],
        {},
        {'maxReadSeq': -1, 'readStateVersion': 1},
        {'maxReadSeq': '05', 'readStateVersion': 1},
        {'seq': '5', 'readStateVersion': 1},
      ]) {
        expect(
          w.conversationReads.acceptReadAllAck(
            'c1',
            receipt,
            serverId: 's1',
            principalId: 'alice',
          ),
          isFalse,
        );
      }
      for (final identity in [('s2', 'alice'), ('s1', 'carol')]) {
        expect(
          w.conversationReads.acceptReadAllAck(
            'c1',
            {'maxReadSeq': 5, 'readStateVersion': 1},
            serverId: identity.$1,
            principalId: identity.$2,
          ),
          isFalse,
        );
      }
      await w.flushCache();
      expect(w.conversationReads.unread['c1'], 3);
      expect(w.conversationReads.mentions, {'c1'});
      expect(w.conversationReads.newFlags, {'c1'});
      expect(w.notifications, 0);
      expect(f.cache.writes, isEmpty);
      expect(f.client.reads, 0);
    },
  );

  test('B7 read-all accepts legacy seq without sending another POST', () async {
    final f = _Fixture(), w = f.root;
    expect(
      w.conversationReads.acceptReadAllAck(
        'c1',
        {'seq': 5, 'readStateVersion': 4},
        serverId: 's1',
        principalId: 'alice',
      ),
      isTrue,
    );
    await w.flushCache();
    expect(w.readState.state('s1', 'alice', 'c1')?['readStateVersion'], 4);
    expect(w.conversationReads.unread['c1'], 0);
    expect(w.conversationReads.mentions, isEmpty);
    expect(w.conversationReads.newFlags, isEmpty);
    expect(w.notifications, 1);
    expect(f.cache.writes.map((e) => e.$3), ['read-frontiers', 'unread']);
    expect(f.client.reads, 0);
  });

  test('B8 borrowed markRead dispatches private I/O to the original window receiver once', () async {
    final f = _Fixture(), source = f.root, page = f.make(source: f.root);
    page.conversationReads.unread = {'c1': 8};
    await page.markRead('c1');
    expect(f.client.reads, 1);
    expect(source.markEntrypoints, 0);
    expect(page.markEntrypoints, 1);
    expect(source.conversationReads.readPosts['c1'], 1);
    expect(page.conversationReads.readPosts, isEmpty);
    expect(source.conversationReads.unread['c1'], 0);
    expect(page.conversationReads.unread['c1'], 8);
    expect(identical(page.readState, source.readState), isTrue);
  });

  test('B8 selectChannel clears optimistically and a sent receipt suppresses finally reconcile', () async {
    final f = _Fixture(), w = f.root;
    f.client.pendingPage = Completer<Map<String, dynamic>>();
    final open = w.selectChannel(w.channels.first);
    expect(w.conversationReads.unread['c1'], 0);
    expect(w.conversationReads.mentions, isEmpty);
    expect(f.client.reads, 0);
    f.client.pendingPage!.complete({
      'messages': [_row('m5', 5)],
      'threadSummariesByParentMessageId': {},
    });
    await open;
    expect(f.client.reads, 1);
    expect(f.client.countersAtPost, [1]);
    expect(w.refreshes, 0);
  });

  test(
    'B8 selectChannel finally restores unread when no visible receipt was sent',
    () async {
      final f = _Fixture(), w = f.root;
      // No prior visible rows may remain after this fresh empty page.
      w.messageWindows.visibleIds.clear();
      f.client.rows = [];
      final open = w.selectChannel(w.channels.first);
      expect(w.conversationReads.unread['c1'], 0);
      await open;
      await w.lastReconcile;
      expect(f.client.reads, 0);
      expect(w.conversationReads.readPosts, isEmpty);
      expect(w.refreshes, 1);
      expect(w.conversationReads.unread['c1'], 7);
    },
  );
}
