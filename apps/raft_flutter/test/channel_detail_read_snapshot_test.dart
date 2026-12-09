import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';

import 'message_presentation_test.dart' show fixture;

Map<String, dynamic> _detail({
  String id = 'c1',
  String server = 's1',
  Map<String, Object>? frontier,
}) => {
  'id': id,
  'serverId': server,
  'type': 'channel',
  'name': 'test',
  'joined': true,
  'readState': ?frontier,
};

Map<String, Object> _present(int version, {bool marked = false}) => {
  'kind': 'present',
  'maxReadSeq': '42',
  'readStateVersion': version,
  'markedUnread': marked,
  'latestActivity': {'seq': '42'},
};

int? _version(WorkspaceController w) =>
    w.readState.state('s1', 'alice', 'c1')?['readStateVersion'] as int?;

void _updateLocalCursor(WorkspaceController w, int version) {
  expect(
    w.readState.consumeUpdate(
      {
        'serverId': 's1',
        'scopeId': 'c1',
        'maxReadSeq': 42,
        'readStateVersion': version,
      },
      serverId: 's1',
      principalId: 'alice',
    ),
    'accepted',
  );
  w.conversationReads.acceptMark('c1', version, true);
}

void main() {
  test(
    'channel detail projects one read change even for identical row data',
    () async {
      final (w, api) = await fixture('owner');
      addTearDown(w.dispose);
      var detail = _detail(frontier: _present(4, marked: true));
      final held = RaftChannel(detail);
      w.channel = held;
      w.channels = [held];
      w.conversationReads
        ..unread = {'c1': 3, 'other': 2}
        ..mentions = {'c1', 'other'};
      var changes = 0;
      w.addListener(() => changes++);
      api.routes['GET /channels/c1'] = (_) => detail;

      await w.refreshChannel('c1');
      expect(_version(w), 4);
      expect(w.readState.state('s1', 'alice', 'c1')?['maxReadSeq'], 42);
      expect(w.conversationReads.unread, {'c1': 0, 'other': 2});
      expect(w.conversationReads.mentions, {'other'});
      expect(w.conversationReads.marks.marked, {'c1'});
      expect(w.channels.single, same(held));
      expect(changes, 1);

      await w.refreshChannel('c1');
      expect(w.channels.single, same(held));
      expect(changes, 1);

      detail = _detail();
      await w.refreshChannel('c1');
      expect(_version(w), 4);
      expect(w.conversationReads.marks.marked, {'c1'});

      detail = _detail(frontier: {'kind': 'absent'});
      await w.refreshChannel('c1');
      expect(_version(w), isNull);
      expect(w.conversationReads.marks.marked, isEmpty);
      expect(
        api.calls.where((r) => r.method == 'GET').map((r) => r.path),
        List.filled(4, '/channels/c1'),
      );
    },
  );

  test(
    'detail cannot supersede a cursor and mark accepted during its flight',
    () async {
      final (w, api) = await fixture('owner');
      addTearDown(w.dispose);
      for (final (incoming, newer) in [
        (_present(10), 7),
        ({'kind': 'absent'}, 8),
      ]) {
        final started = Completer<void>();
        final answer = Completer<Map<String, dynamic>>();
        api.routes['GET /channels/c1'] = (_) {
          started.complete();
          return answer.future;
        };
        final refreshing = w.refreshChannel('c1');
        await started.future;
        _updateLocalCursor(w, newer);
        answer.complete(_detail(frontier: incoming));
        await refreshing;
        expect(_version(w), newer);
        expect(w.conversationReads.marks.marked, {'c1'});
      }
    },
  );

  test(
    'foreign detail leaves the accepted row, cursor and mark alone',
    () async {
      final (w, api) = await fixture('owner');
      addTearDown(w.dispose);
      _updateLocalCursor(w, 7);
      final held = w.channels.single;
      for (final detail in [
        _detail(id: 'foreign', frontier: _present(8)),
        _detail(server: 's2', frontier: _present(8)),
      ]) {
        api.routes['GET /channels/c1'] = (_) => detail;
        await w.refreshChannel('c1');
        expect(w.channels.single, same(held));
        expect(_version(w), 7);
        expect(w.conversationReads.marks.marked, {'c1'});
        expect(w.readState.state('s2', 'alice', 'c1'), isNull);
        expect(w.readState.state('s1', 'alice', 'foreign'), isNull);
      }
    },
  );

  test(
    'an absent detail cannot undo a mark-only update during its flight',
    () async {
      final (w, api) = await fixture('owner');
      addTearDown(w.dispose);
      final started = Completer<void>();
      final answer = Completer<Map<String, dynamic>>();
      api.routes['GET /channels/c1'] = (_) {
        started.complete();
        return answer.future;
      };
      final refreshing = w.refreshChannel('c1');
      await started.future;
      w.conversationReads.acceptMark('c1', 7, true);
      answer.complete(_detail(frontier: {'kind': 'absent'}));
      await refreshing;
      expect(_version(w), isNull);
      expect(w.conversationReads.marks.marked, {'c1'});
    },
  );

  test('details requested before revocation cannot readmit a scope', () async {
    final (w, api) = await fixture('owner');
    addTearDown(w.dispose);
    final started = Completer<void>();
    final answer = Completer<Map<String, dynamic>>();
    api.routes['GET /channels/c1'] = (_) {
      started.complete();
      return answer.future;
    };
    final refreshing = w.refreshChannel('c1');
    await started.future;
    w.sessionScope.revokeChannel('c1');
    final admitted = _detail(frontier: _present(8, marked: true));
    answer.complete(admitted);
    await refreshing;
    expect(w.sessionScope.revokedChannels, contains('c1'));
    expect(_version(w), isNull);
    expect(w.conversationReads.marks.marked, isEmpty);

    api.routes['GET /channels/c1'] = (_) => admitted;
    await w.refreshChannel('c1');
    expect(w.sessionScope.revokedChannels, isNot(contains('c1')));
    expect(_version(w), 8);
    expect(w.conversationReads.marks.marked, {'c1'});
  });
}
