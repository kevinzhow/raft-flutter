import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/data/workspace_live_sync.dart';
import 'package:raft_sync/raft_sync.dart';

import 'message_presentation_test.dart' show MessageAdapter;

const _snapshotPaths = {
  '/channels/inbox',
  '/channels/unread',
  '/channels/threads/followed',
};
const _channel = {
  'id': 'c1',
  'type': 'channel',
  'joined': true,
  'serverId': 's1',
};
const _frontier = {
  'kind': 'present',
  'maxReadSeq': '10',
  'readStateVersion': 1,
  'latestActivity': {'seq': '20'},
};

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
}

Future<void> _settle() async {
  for (var turn = 0; turn < 8; turn++) {
    await Future<void>.delayed(Duration.zero);
  }
}

class _Fixture {
  final MessageAdapter api;
  final WorkspaceController w;
  final SyncChangesSession session;

  const _Fixture(this.api, this.w, this.session);

  static Future<_Fixture> mount({
    bool dm = false,
    String display = '20',
    String sidebarLatest = '20',
  }) async {
    final api = MessageAdapter();
    final channel = {..._channel, if (dm) 'type': 'dm'};
    api.routes.addAll({
      'POST /auth/login': (_) => {
        'accessToken': 'fixture-only',
        'refreshToken': 'fixture-only',
        'user': {'id': 'alice'},
      },
      'GET /servers': (_) => [
        {'id': 's1', 'role': 'owner'},
      ],
      'GET /channels': (_) => [if (!dm) channel],
      'GET /channels/dm': (_) => [if (dm) channel],
      'GET /channels/threads/followed': (_) => {'threads': []},
      'GET /channels/unread': (_) => {
        'channels': {
          'c1': {
            'unreadCount': 3,
            'hasMention': true,
            'readState': {
              ..._frontier,
              'latestActivity': {'seq': sidebarLatest},
            },
          },
        },
      },
      'GET /channels/inbox': (_) => {
        'items': [
          {
            'kind': dm ? 'dm' : 'channel',
            'channelId': 'c1',
            'latestActivitySeq': display,
            'unreadCount': 3,
            'hasMention': true,
            'firstUnreadMessageId': 'm20',
            'readState': _frontier,
          },
        ],
        'totalUnreadCount': 3,
      },
      'GET /sync/changes': (_) => {
        'cursor': 'start',
        'changes': [],
        'hasMore': false,
      },
    });
    final client = _Client(api);
    addTearDown(client.ingress.close);
    await client.login('fixture', 'fixture');
    client.selectServer('s1');
    final w = WorkspaceController(client);
    addTearDown(w.dispose);
    w.server = RaftRecord({'id': 's1', 'role': 'owner'});
    w.channels = [if (!dm) RaftChannel(channel)];
    w.dms = [if (dm) RaftChannel(channel)];
    final activity = w.activityUnread;
    client.ingress.add(const RaftEvent('connected', null));
    client.ingress.add(const RaftEvent('connected', null));
    final session = WorkspaceLiveSync.of(client).syncSession!;
    final waiting = Stopwatch()..start();
    while (!session.hasCursor ||
        !activity.hasAcceptedWindow ||
        !w.conversationReads.unread.containsKey('c1') ||
        !w.followedThreads.loaded) {
      if (waiting.elapsed > const Duration(seconds: 3)) {
        fail('The reconnect did not accept its initial snapshots.');
      }
      await _settle();
    }
    expect(session.hasCursor, isTrue);
    expect(w.activityUnread.totalUnreadCount, 3);
    expect(w.conversationReads.unread['c1'], 3);
    return _Fixture(api, w, session);
  }

  Future<List<String>> pull(Map<String, Object> change) async {
    api.calls.clear();
    api.routes['GET /sync/changes'] = (request) {
      expect(request.queryParameters['since'], 'start');
      expect(request.headers['X-Server-Id'], 's1');
      return {
        'cursor': 'next',
        'hasMore': false,
        'changes': [
          {'entity': 'conversation', 'op': 'stale', 'id': 'c1', ...change},
        ],
      };
    };
    expect(await session.pull(), SyncPullResult.applied);
    await _settle();
    expect(
      api.calls.where((call) => call.path == '/sync/changes'),
      hasLength(1),
    );
    return api.calls
        .map((call) => call.path)
        .where(_snapshotPaths.contains)
        .toList();
  }

  Object? get acceptedVersion =>
      w.readState.state('s1', 'alice', 'c1')?['readStateVersion'];
}

void main() {
  const read = {'readSeq': 20, 'readStateVersion': 2};

  for (final kind in ['channel', 'dm']) {
    test(
      'a full $kind read patches the sidebar and both Activity windows',
      () async {
        final f = await _Fixture.mount(dm: kind == 'dm');
        expect(await f.pull({'read': read}), isEmpty);
        expect(f.acceptedVersion, 2);
        expect(f.w.conversationReads.unread['c1'], 0);
        expect(f.w.conversationReads.mentions, isNot(contains('c1')));
        expect(f.w.activityUnread.totalUnreadCount, 0);
        expect(f.w.activityUnread.acceptedRows.single['unreadCount'], 0);
        final kept = f.w.activityUnread.windowSince(0)!['items'] as List;
        expect((kept.single as Map)['firstUnreadMessageId'], isNull);
      },
    );
  }

  for (final place in ['Activity', 'sidebar']) {
    test(
      'a newer $place frontier preserves unread and requests snapshots',
      () async {
        final f = await _Fixture.mount(
          display: place == 'Activity' ? '21' : '20',
          sidebarLatest: place == 'sidebar' ? '21' : '20',
        );
        expect(await f.pull({'read': read}), containsAll(_snapshotPaths));
        expect(f.acceptedVersion, 1);
        expect(f.w.conversationReads.unread['c1'], 3);
        expect(f.w.activityUnread.totalUnreadCount, 3);
      },
    );
  }

  test(
    'a read covered only by the retained inbox refreshes the unread total',
    () async {
      final f = await _Fixture.mount();
      final store = f.w.activityUnread;
      const otherRow = {
        'kind': 'channel',
        'channelId': 'c2',
        'latestActivitySeq': '21',
        'unreadCount': 2,
        'hasMention': true,
      };
      store.acceptWindow({
        'items': [otherRow],
        'totalUnreadCount': 5,
      }, scope: store.scope);
      expect(store.acceptedRows.single['channelId'], 'c2');
      final kept = store.windowSince(0)!['items'] as List;
      expect((kept.single as Map)['channelId'], 'c1');
      expect(store.totalUnreadCount, 5);

      f.api.routes['GET /channels/inbox'] = (_) => {
        'items': [otherRow],
        'totalUnreadCount': 2,
      };
      f.api.routes['GET /channels/unread'] = (_) => {
        'channels': {
          'c1': {
            'unreadCount': 0,
            'hasMention': false,
            'readState': {
              ..._frontier,
              'maxReadSeq': '20',
              'readStateVersion': 2,
            },
          },
        },
      };

      expect(await f.pull({'read': read}), contains('/channels/inbox'));
      expect(store.totalUnreadCount, 2);
      expect(store.windowSince(0)!['totalUnreadCount'], 2);
      expect(f.w.conversationReads.unread['c1'] ?? 0, 0);
    },
  );

  test(
    'a mixed read and follow change stays on snapshot reconciliation',
    () async {
      final f = await _Fixture.mount();
      expect(
        await f.pull({
          'read': read,
          'follow': {'followed': true, 'threadDone': false},
        }),
        containsAll(_snapshotPaths),
      );
      expect(f.acceptedVersion, 1);
      expect(f.w.activityUnread.totalUnreadCount, 3);
    },
  );
}
