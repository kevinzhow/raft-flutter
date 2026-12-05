// The idle-push rule for the sidebar (#396): the reader has scrolled down
// their conversation list, touches nothing, and a live message arrives for a
// conversation below their viewport. In "Recent" order the server's change
// moves that conversation to the top of its section, which is allowed. What is
// not allowed is the row the reader is looking at moving: a row inserted above
// the viewport must keep the rows under their eyes where they are painted.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';

import 'mounted_message_navigation_test.dart' show pageFixture, mountPage;
import 'support/live_frame_stability.dart';

const _channels = 40;

/// Channel [i], newest first, each with a server activity time of its own.
RaftChannel _channel(int i) => RaftChannel({
  'id': 'c$i',
  'name': 'Channel $i',
  'joined': true,
  'lastMessageAt': DateTime.utc(
    2026,
    10,
    1,
  ).add(Duration(hours: _channels - i)).toIso8601String(),
});

bool _isRowKey(String key) => key.startsWith('sidebar-channel-');

void main() {
  testWidgets('a live message below a resting reader keeps their sidebar rows '
      'in place', (t) async {
    final (w, api) = await pageFixture(t);
    api.routes['GET /agents'] = (_) => [];
    w.channels = [for (var i = 0; i < _channels; i++) _channel(i)];
    // "Recent": the section is ordered by the server's activity time, so a
    // live message reorders it. The manual order would never move a row.
    w.sidebarOrder = {'channelSortMode': 'recent'};
    await mountPage(t, w, false);
    addTearDown(() async {
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
    });

    final sidebar = find.byKey(const Key('workspace-sidebar'));
    final scroll = t.state<ScrollableState>(
      find.descendant(of: sidebar, matching: find.byType(Scrollable)).first,
    );

    // The reader scrolls down their conversations and stops.
    scroll.position.jumpTo(scroll.position.maxScrollExtent / 2);
    await t.pumpAndSettle();

    final surface = ListSurface(
      position: () => scroll.position,
      rows: () => paintedRows(t, of: sidebar, where: _isRowKey),
    );
    final resting = surface.rows();
    expect(
      resting.length,
      greaterThan(3),
      reason: 'the reader must be resting on a list of conversations',
    );
    expect(
      resting.keys.contains('sidebar-channel-c0'),
      false,
      reason: 'the reader must have scrolled past the top of the section',
    );

    final watch = LiveFrameWatch(t, surface);
    // A conversation well below the reader says something newer than every
    // other conversation, so the server's order puts it at the top.
    await watch.land(
      'a live message promotes a conversation from below the '
      'reader',
      Pinning.rows,
      () {
        w.messageDomain.ledger.ingest([
          {
            'id': 'live-1',
            'channelId': 'c${_channels - 3}',
            'seq': '9000',
            'senderId': 'bob',
            'senderType': 'user',
            'createdAt': DateTime.utc(2026, 10, 9).toIso8601String(),
          },
        ], expectedGeneration: w.messageDomain.ledger.generation);
        w.notifyListeners();
      },
    );
    watch.expectSteady();

    expect(
      w.messageDomain.ledger.latestCreatedAt('c${_channels - 3}'),
      DateTime.utc(2026, 10, 9),
      reason: 'the live message is the one the order reads',
    );
  });
}
