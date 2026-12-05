import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/sidebar_projection.dart';

import 'message_presentation_test.dart' show fixture;

RaftChannel _external(String id, String name) => RaftChannel({
  'id': id,
  'name': name,
  'type': 'channel',
  'joined': true,
  'hasExternalRelation': true,
});

/// The socket's own entry, as `workspace_session` uses it.
void deliver(WorkspaceController w, Map<String, dynamic> row) => w
    .messageDomain
    .session
    .messages
    .consumeMessageEvent(RaftEvent('message:new', row));

Map<String, dynamic> message(String channelId, String id, String createdAt) => {
  'id': id,
  'channelId': channelId,
  'seq': '9',
  'senderId': 'bob',
  'content': 'later',
  'createdAt': createdAt,
};

/// Web channelStore `channelActivity` (store/channelDomain.ts): the sidebar's
/// recency input. `touchChannelActivity` runs for a delivered message; a
/// message *read* never writes it, so Web's rows hold still when a
/// conversation is opened.
void main() {
  test('a loaded history is not activity, and a delivery is', () async {
    final (w, api) = await fixture('owner');
    addTearDown(w.dispose);
    w.messageDomain.ledger.switchServer('s1');
    for (final id in ['x1', 'x2', 'x3']) {
      api.routes['GET /messages/channel/$id'] = (_) => {
        'messages': [
          {
            'id': 'm-$id',
            'channelId': id,
            'seq': '5',
            'senderId': 'bob',
            'content': 'hi',
            'createdAt': '2026-11-30T00:00:00Z',
          },
        ],
      };
      api.routes['POST /channels/$id/read'] = (_) => {};
    }
    w.channels = [
      _external('x1', 'alpha'),
      _external('x2', 'beta'),
      _external('x3', 'gamma'),
    ];
    // The sidebar's own recency projection, with the activity source
    // workspace_view.dart `sidebarGroups` hands it.
    List<String> joint() =>
        projectSidebar(
              channels: w.channels,
              dms: w.dms,
              preferences: const {'jointChannelSortMode': 'recent'},
              activity: w.conversationReads.channelActivity,
            )
            .singleWhere((g) => g.id == 'system:joint')
            .entries
            .map((e) => e.key)
            .toList();

    expect(joint(), ['channel:x1', 'channel:x2', 'channel:x3']);
    await w.selectChannel(w.channels.last, navigate: false);
    // The page landed, so the local ledger holds a stamp for that channel.
    expect(
      w.messageDomain.ledger.latestCreatedAt('x3'),
      DateTime.utc(2026, 11, 30),
    );
    expect(w.conversationReads.channelActivity, isNot(contains('x3')));
    expect(joint(), ['channel:x1', 'channel:x2', 'channel:x3']);

    deliver(w, message('x3', 'live-x3', '2026-12-01T00:00:00Z'));
    expect(joint(), ['channel:x3', 'channel:x1', 'channel:x2']);
  });

  test('an echo of a row already held still stamps its channel', () async {
    final (w, _) = await fixture('owner');
    addTearDown(w.dispose);
    w.messageDomain.ledger.switchServer('s1');
    w.channels = [_external('x1', 'alpha'), _external('x2', 'beta')];
    // The sender's own send: its answer accepted the row before the socket
    // echoed it, so the echo arrives for a message the ledger already holds.
    final own = message('x2', 'own-send', '2026-12-01T00:00:00Z');
    w.messageDomain.ledger.ingest([
      own,
    ], expectedGeneration: w.messageDomain.ledger.generation);
    deliver(w, own);
    expect(
      w.conversationReads.channelActivity['x2'],
      DateTime.utc(2026, 12, 1),
    );
  });

  test(
    'activity only moves forward and never takes this device clock',
    () async {
      final (w, _) = await fixture('owner');
      addTearDown(w.dispose);
      final reads = w.conversationReads;
      reads.noteChannelActivity('c', '2026-12-01T00:00:00Z');
      // Sparse sequences: an earlier frame can land after a later one.
      reads.noteChannelActivity('c', '2026-11-01T00:00:00Z');
      reads.noteChannelActivity('c', null);
      reads.noteChannelActivity('c', 'not a date');
      expect(reads.channelActivity['c'], DateTime.utc(2026, 12, 1));
      reads.noteChannelActivity('d', null);
      expect(reads.channelActivity, isNot(contains('d')));
      // Web's removeChannel drops the entry with the channel, and its
      // clearChannelState drops the whole slice on a server switch.
      reads.clearRevokedChannel('c');
      expect(reads.channelActivity, isEmpty);
      reads.noteChannelActivity('c', '2026-12-01T00:00:00Z');
      reads.resetProjection();
      expect(reads.channelActivity, isEmpty);
    },
  );
}
