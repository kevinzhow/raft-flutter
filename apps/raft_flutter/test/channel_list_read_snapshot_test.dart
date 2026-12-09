import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';

import 'message_presentation_test.dart' show fixture;

Map<String, dynamic> _row(
  String id, {
  String type = 'channel',
  String? server,
  Map<String, Object>? frontier,
}) => {
  'id': id,
  'name': id,
  'type': type,
  'joined': true,
  'serverId': ?server,
  'readState': ?frontier,
};

Map<String, Object> _frontier(
  int version,
  int through, {
  int? latest,
  bool marked = false,
}) => {
  'kind': 'present',
  'maxReadSeq': '$through',
  'readStateVersion': version,
  'markedUnread': marked,
  if (latest != null) 'latestActivity': {'seq': '$latest'},
};

Map<String, dynamic>? _state(WorkspaceController w, String scope) =>
    w.readState.state('s1', 'alice', scope);

void _acceptCursor(WorkspaceController w, String scope, int version) {
  w.readState.consumeUpdate(
    {
      'serverId': 's1',
      'scopeId': scope,
      'maxReadSeq': 10,
      'readStateVersion': version,
    },
    serverId: 's1',
    principalId: 'alice',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('channel and DM list refresh accepts each viewer cursor and clears covered unread', () async {
    final (w, api) = await fixture('owner');
    addTearDown(w.dispose);
    w.conversationReads
      ..unread = {'c1': 3, 'd1': 2}
      ..mentions = {'c1', 'd1'};
    api.routes['GET /channels'] = (_) => [
      _row('c1', server: 's1', frontier: _frontier(4, 10, latest: 10)),
    ];
    // The pinned /channels/dm response binds to the request's server and
    // carries the frontier without a duplicate serverId on the DM row.
    api.routes['GET /channels/dm'] = (_) => [
      _row('d1', type: 'dm', frontier: _frontier(6, 20, latest: 20)),
    ];

    await w.refreshChannels();

    expect(
      api.calls
          .where((request) => request.method == 'GET')
          .map((request) => request.path),
      unorderedEquals(['/channels', '/channels/dm']),
    );
    expect(_state(w, 'c1')?['maxReadSeq'], 10);
    expect(_state(w, 'c1')?['readStateVersion'], 4);
    expect(_state(w, 'd1')?['maxReadSeq'], 20);
    expect(_state(w, 'd1')?['readStateVersion'], 6);
    expect(w.conversationReads.unread, {'c1': 0, 'd1': 0});
    expect(w.conversationReads.mentions, isEmpty);
  });

  test(
    'list read facts preserve newer activity and an intentional unread hold',
    () async {
      final (w, api) = await fixture('owner');
      addTearDown(w.dispose);
      w.conversationReads
        ..unread = {'c1': 3, 'd1': 2}
        ..mentions = {'c1', 'd1'};
      w.conversationReads.latestActivity['c1'] = BigInt.from(11);
      w.conversationReads.queue.rememberManualUnread('d1');
      api.routes['GET /channels'] = (_) => [
        _row('c1', server: 's1', frontier: _frontier(4, 10, latest: 10)),
      ];
      api.routes['GET /channels/dm'] = (_) => [
        _row('d1', type: 'dm', frontier: _frontier(6, 20, latest: 20)),
      ];

      await w.refreshChannels();

      expect(_state(w, 'c1')?['maxReadSeq'], 10);
      expect(_state(w, 'd1')?['maxReadSeq'], 20);
      expect(w.conversationReads.unread, {'c1': 3, 'd1': 2});
      expect(w.conversationReads.mentions, {'c1', 'd1'});
    },
  );

  test('list snapshots set newly marked channel and DM attention', () async {
    final (w, api) = await fixture('owner');
    addTearDown(w.dispose);
    w.conversationReads
      ..unread = {'c1': 2, 'd1': 1}
      ..mentions = {'c1', 'd1'};
    api.routes['GET /channels'] = (_) => [
      _row(
        'c1',
        server: 's1',
        frontier: _frontier(2, 10, latest: 10, marked: true),
      ),
    ];
    api.routes['GET /channels/dm'] = (_) => [
      // A usable mark can arrive before the server has any latest activity.
      _row('d1', type: 'dm', frontier: _frontier(2, 10, marked: true)),
    ];

    await w.refreshChannels();

    expect(_state(w, 'c1')?['readStateVersion'], 2);
    expect(_state(w, 'd1')?['readStateVersion'], 2);
    expect(w.conversationReads.marks.marked, {'c1', 'd1'});
    expect(w.conversationReads.unread, {'c1': 2, 'd1': 1});
    expect(w.conversationReads.mentions, {'c1', 'd1'});
  });

  test(
    'a newer unmarked list snapshot clears the flag and covered unread',
    () async {
      final (w, api) = await fixture('owner');
      addTearDown(w.dispose);
      _acceptCursor(w, 'c1', 1);
      w.conversationReads
        ..unread = {'c1': 2}
        ..mentions = {'c1'}
        ..newFlags = {'c1'};
      w.conversationReads.marks.accept('c1', 1, true);
      api.routes['GET /channels'] = (_) => [
        _row('c1', server: 's1', frontier: _frontier(2, 12, latest: 12)),
      ];
      api.routes['GET /channels/dm'] = (_) => [];

      await w.refreshChannels();

      expect(_state(w, 'c1')?['readStateVersion'], 2);
      expect(w.conversationReads.marks.stateFor('c1'), (
        version: 2,
        marked: false,
      ));
      expect(w.conversationReads.unread, {'c1': 0});
      expect(w.conversationReads.mentions, isEmpty);
      expect(w.conversationReads.newFlags, isEmpty);
    },
  );

  test('authoritative list absence retires the cursor and its mark', () async {
    final (w, api) = await fixture('owner');
    addTearDown(w.dispose);
    _acceptCursor(w, 'c1', 1);
    w.conversationReads.marks.accept('c1', 1, true);
    api.routes['GET /channels'] = (_) => [
      _row('c1', server: 's1', frontier: {'kind': 'absent'}),
    ];
    api.routes['GET /channels/dm'] = (_) => [];

    await w.refreshChannels();

    expect(_state(w, 'c1'), isNull);
    expect(w.conversationReads.marks.stateFor('c1'), isNull);
    expect(w.conversationReads.marks.marked, isEmpty);
  });

  test('an equal-version list snapshot upgrades the mark without changing the cursor', () async {
    final (w, api) = await fixture('owner');
    addTearDown(w.dispose);
    _acceptCursor(w, 'c1', 2);
    w.conversationReads.marks.accept('c1', 2, false);
    api.routes['GET /channels'] = (_) => [
      _row('c1', server: 's1', frontier: _frontier(2, 11, marked: true)),
    ];
    api.routes['GET /channels/dm'] = (_) => [];

    await w.refreshChannels();

    expect(_state(w, 'c1')?['maxReadSeq'], 10);
    expect(_state(w, 'c1')?['readStateVersion'], 2);
    expect(w.conversationReads.marks.stateFor('c1'), (
      version: 2,
      marked: true,
    ));
  });

  test(
    'a held list snapshot cannot undo a mark-only change or local read',
    () async {
      final (w, api) = await fixture('owner');
      addTearDown(w.dispose);
      _acceptCursor(w, 'read', 2);
      w.conversationReads.marks.accept('read', 2, true);
      final started = Completer<void>();
      final answer = Completer<List<Map<String, dynamic>>>();
      api.routes['GET /channels'] = (_) {
        started.complete();
        return answer.future;
      };
      api.routes['GET /channels/dm'] = (_) => [];

      final refreshing = w.refreshChannels();
      await started.future;
      w.conversationReads.marks
        ..accept('marked', 3, true)
        ..clearForRead('read');
      answer.complete([
        _row('marked', server: 's1', frontier: {'kind': 'absent'}),
        _row('read', server: 's1', frontier: _frontier(2, 10, marked: true)),
      ]);
      await refreshing;

      expect(w.conversationReads.marks.marked, {'marked'});
      expect(w.conversationReads.marks.stateFor('read'), (
        version: 2,
        marked: false,
      ));
    },
  );

  test('held channel list cannot overwrite newer cursors or readmit revoked read state', () async {
    final (w, api) = await fixture('owner');
    addTearDown(w.dispose);
    w.channels = [
      RaftChannel(_row('c1', server: 's1')),
      RaftChannel(_row('c2', server: 's1')),
      RaftChannel(_row('hidden', server: 's1')),
    ];
    final started = Completer<void>();
    final channelList = Completer<List<Map<String, dynamic>>>();
    api.routes['GET /channels'] = (_) {
      started.complete();
      return channelList.future;
    };
    api.routes['GET /channels/dm'] = (_) => [
      _row('foreign', type: 'dm', server: 's2', frontier: _frontier(20, 20)),
    ];

    final refreshing = w.refreshChannels();
    await started.future;
    for (final scope in ['c1', 'c2']) {
      w.readState.consumeUpdate(
        {
          'serverId': 's1',
          'scopeId': scope,
          'maxReadSeq': 12,
          'readStateVersion': 8,
        },
        serverId: 's1',
        principalId: 'alice',
      );
    }
    w.sessionScope.revokeChannel('hidden');
    channelList.complete([
      _row('c1', server: 's1', frontier: {'kind': 'absent'}),
      _row('c2', server: 's1', frontier: _frontier(9, 13, latest: 13)),
      _row('hidden', server: 's1', frontier: _frontier(20, 20, marked: true)),
    ]);
    await refreshing;

    expect(_state(w, 'c1')?['maxReadSeq'], 12);
    expect(_state(w, 'c2')?['maxReadSeq'], 12);
    expect(_state(w, 'hidden'), isNull);
    expect(w.conversationReads.marks.contains('hidden'), isFalse);
    expect(_state(w, 'foreign'), isNull);
  });
}
