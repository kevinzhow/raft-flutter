// Re-selecting the server that is already selected must not drop read cursors
// that are still valid. `client.selectServer` returns at once for the same id
// (packages/raft_client/lib/src/client.dart), so the socket stays up and keeps
// delivering while the workspace re-hydrates; a dropped cursor means
// `receiveUnread`'s already-read guard has nothing to check and an old message
// counts again.
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/platform/workspace_cache.dart';

/// Signs in, answers a read, and is offline for everything else. The channel
/// list and `/channels/unread` both fail, which is the state the symptom was
/// reported in: nothing arrives to correct a count the client invented.
class _Transport implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    final login = o.path == '/auth/login';
    return ResponseBody.fromString(
      jsonEncode(
        login
            ? {
                'accessToken': 'test-only',
                'refreshToken': 'test-only',
                'user': {'id': 'alice'},
              }
            : {'error': 'offline'},
      ),
      login ? 200 : 503,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _Client extends RaftClient {
  _Client()
    : super(
        origin: 'https://example.invalid',
        sessionStore: MemorySessionStore(),
        transport: Dio()..httpClientAdapter = _Transport(),
      );
  final messages = StreamController<RaftEvent>.broadcast(sync: true);
  @override
  Stream<RaftEvent> get events => messages.stream;
  @override
  void connect() {}
  @override
  void joinChannel(String id) {}
  @override
  Future<void> dispose() async {
    await messages.close();
    await super.dispose();
  }
}

const _server = {'id': 's1', 'role': 'owner'};
const _channel = {'id': 'c1', 'name': 'cached-channel', 'joined': true};

/// A live message well behind the read cursor: the reader has seen it.
const _old = RaftEvent('message:new', {
  'id': 'm3',
  'channelId': 'c1',
  'serverId': 's1',
  'seq': '3',
  'senderId': 'bob',
  'senderType': 'user',
  'content': 'read long ago',
  'createdAt': '2026-12-05T00:00:00Z',
});

Future<(WorkspaceController, _Client, DriftWorkspaceCache)> _workspace() async {
  final client = _Client();
  await client.login('test', 'test');
  client.selectServer('s1');
  final db = DriftWorkspaceCache(NativeDatabase.memory());
  final channel = RaftChannel(Map<String, dynamic>.from(_channel));
  final w = WorkspaceController(client, cache: db)
    ..server = RaftRecord(Map<String, dynamic>.from(_server))
    ..channel = channel
    ..channels = [channel];
  await db.write(client.origin, 'alice', 's1', 'channels', '', {
    'channels': [channel.json],
    'dms': <Map<String, dynamic>>[],
  });
  await db.write(client.origin, 'alice', 's1', 'selection', '', 'c1');
  // The selection that really selects it, so the session holds an identity.
  // Everything after this is a second selection of the same one.
  await w.selectServer(RaftRecord(Map<String, dynamic>.from(_server)));
  return (w, client, db);
}

/// A read accepted here, as `read_state:updated` from another device leaves
/// it. The ledger is the only copy: the persist is queued behind the device
/// write path, each key's write is swallowed on its own
/// (`workspace_device_store.dart`), `persistUnread` writes `unread` alone, and
/// the restore takes whatever did land.
String _acceptRead(WorkspaceController w) => w.readState.consumeUpdate(
  {'serverId': 's1', 'scopeId': 'c1', 'maxReadSeq': 5, 'readStateVersion': 7},
  serverId: 's1',
  principalId: 'alice',
);

/// The mobile workspace switcher lists the current server as a tappable row,
/// and Refresh re-selects `servers.first`; neither checks that it is already
/// selected (features/workspace_view.dart).
Future<void> _reselect(WorkspaceController w) =>
    w.selectServer(RaftRecord(Map<String, dynamic>.from(_server)));

void main() {
  test('re-selecting the selected server keeps the cursors it holds', () async {
    final (w, client, db) = await _workspace();
    addTearDown(() async {
      w.dispose();
      await db.close();
      await client.dispose();
    });
    expect(_acceptRead(w), 'accepted');
    await _reselect(w);
    expect(
      w.readState.state('s1', 'alice', 'c1')?['maxReadSeq'],
      5,
      reason:
          'the same server and principal: the cursor is still that '
          "scope's cursor",
    );
  });

  test('after a re-select whose reads all fail, an already-read message is '
      'still read', () async {
    final (w, client, db) = await _workspace();
    addTearDown(() async {
      w.dispose();
      await db.close();
      await client.dispose();
    });
    _acceptRead(w);
    // The channel list and `/channels/unread` both answer 503, so nothing
    // arrives to correct an invented count: `refreshUnread` keeps the accepted
    // counts through a failure by design.
    await _reselect(w);
    client.messages.add(_old);
    await Future<void>.delayed(Duration.zero);
    expect(
      w.conversationReads.unread['c1'] ?? 0,
      0,
      reason: 'the cursor covers seq 3, so the reader has seen it',
    );
  });

  test('a real server switch still drops the cursors', () async {
    final (w, client, db) = await _workspace();
    addTearDown(() async {
      w.dispose();
      await db.close();
      await client.dispose();
    });
    _acceptRead(w);
    await w.selectServer(RaftRecord({'id': 's2', 'role': 'owner'}));
    expect(w.readState.state('s1', 'alice', 'c1'), isNull);
  });

  test('a different principal on the same server drops the cursors', () async {
    final (w, client, db) = await _workspace();
    addTearDown(() async {
      w.dispose();
      await db.close();
      await client.dispose();
    });
    _acceptRead(w);
    client.user = RaftRecord({'id': 'bob', 'displayName': 'Bob'});
    await _reselect(w);
    expect(w.readState.state('s1', 'alice', 'c1'), isNull);
  });
}
