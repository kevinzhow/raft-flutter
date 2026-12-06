import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/feedback_unread.dart';

class _AccountClient extends RaftClient {
  _AccountClient()
    : super(
        origin: 'https://example.invalid',
        sessionStore: MemorySessionStore(),
      );

  final socket = StreamController<RaftEvent>.broadcast(sync: true);
  final reads = <Completer<Object?>>[];
  @override
  Stream<RaftEvent> get events => socket.stream;

  @override
  Future<dynamic> getForAccount(String path, {Map<String, dynamic>? query}) {
    expect(path, '/product-feedback/tickets');
    // Every Hands app's tickets (Web FEEDBACK_LIST_ALL_SOURCES).
    expect(query, {'limit': 1, 'sources': 'all', 'degraded_ok': 1});
    final read = Completer<Object?>();
    reads.add(read);
    return read.future;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'FeedbackUnreadState applies only the current account count push',
    () async {
      final client = _AccountClient()
        ..serverId = 'workspace'
        ..user = RaftRecord({'id': 'alice'});
      final workspace = WorkspaceController(client)
        ..server = RaftRecord({'id': 'workspace', 'role': 'member'});
      addTearDown(() async {
        workspace.dispose();
        await client.socket.close();
      });

      final unread = FeedbackUnreadState.of(workspace);
      final release = unread.retain();
      addTearDown(release);
      client.reads.single.complete({'unread_total': 1});
      await Future<void>.delayed(Duration.zero);
      client.socket.add(
        const RaftEvent('product_feedback:app_unread', {
          'source': 'android',
          'unreadTotal': 7,
        }),
      );
      client.socket.add(
        const RaftEvent('product_feedback:unread', {
          'userId': 'bob',
          'unreadTotal': 8,
        }),
      );
      expect(unread.count, 1);
      client.socket.add(const RaftEvent('connected', {}));
      final listRead = unread.capture(list: true);
      client.socket.add(
        const RaftEvent('product_feedback:unread', {
          'userId': 'alice',
          'unreadTotal': 3,
        }),
      );
      expect(unread.count, 3);
      client.reads.last.complete({'unread_total': 1});
      listRead(2);
      await Future<void>.delayed(Duration.zero);
      expect(unread.count, 3);
      client.socket.add(const RaftEvent('connected', {}));
      client.reads.last.complete({'unread_total': 4});
      await Future<void>.delayed(Duration.zero);
      expect(unread.count, 4);
    },
  );
  test('the dot sums every app\'s total once a list read carries unread_by_source; each push replaces its app\'s share', () async {
    final client = _AccountClient()
      ..serverId = 'workspace'
      ..user = RaftRecord({'id': 'alice'});
    final workspace = WorkspaceController(client)
      ..server = RaftRecord({'id': 'workspace', 'role': 'member'});
    addTearDown(() async {
      workspace.dispose();
      await client.socket.close();
    });
    void push(String name, Map<String, Object?> payload) =>
        client.socket.add(RaftEvent(name, payload));

    final unread = FeedbackUnreadState.of(workspace);
    final release = unread.retain();
    addTearDown(release);
    client.reads.single.complete({
      'unread_total': 1,
      'unread_by_source': {'web': 1, 'android': 2, 'desktop': 9},
    });
    await Future<void>.delayed(Duration.zero);
    expect(unread.count, 3);
    push('product_feedback:app_unread', {
      'source': 'android',
      'unreadTotal': 5,
    });
    expect(unread.count, 6);
    // The web's total never comes on this event; unknown apps are not counted.
    push('product_feedback:app_unread', {'source': 'web', 'unreadTotal': 9});
    push('product_feedback:app_unread', {'source': 'mac', 'unreadTotal': 9});
    push('product_feedback:app_unread', {'source': 'ios', 'unreadTotal': -1});
    expect(unread.count, 6);
    push('product_feedback:unread', {'userId': 'alice', 'unreadTotal': 0});
    expect(unread.count, 5);
    // A ticket read in this app is the web app's total.
    unread.capture(list: false)(2);
    expect(unread.count, 7);
    // An app missing from a later read keeps its last value.
    client.socket.add(const RaftEvent('connected', {}));
    client.reads.last.complete({
      'unread_total': 3,
      'unread_by_source': {'ios': 1},
    });
    await Future<void>.delayed(Duration.zero);
    expect(unread.count, 8);
    // A server that stops sending it: the dot is the web's total again.
    client.socket.add(const RaftEvent('connected', {}));
    client.reads.last.complete({'unread_total': 4});
    await Future<void>.delayed(Duration.zero);
    expect(unread.count, 4);
    push('product_feedback:app_unread', {
      'source': 'android',
      'unreadTotal': 1,
    });
    expect(unread.count, 4);
  });
}
