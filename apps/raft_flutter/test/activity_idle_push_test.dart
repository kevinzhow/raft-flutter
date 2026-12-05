// The idle-push rule for the Activity list (#396): the reader is resting at a
// mid position, touches nothing, and a burst of live frames lands. The rows
// under their eyes must keep their painted place, and the rows they can see
// must keep their order.
//
// Activity already anchors the reader: the list scrolls on a
// `RaftAnchoredScrollController`, and `ResourceListUpdates._capture` records a
// visible row before the next layout so rows that land above it move the scroll
// position instead of the reader. What that capture misses is this list's own
// shape. Activity builds one `SliverList.separated` per day group, and the
// capture walks to the first `RenderSliverMultiBoxAdaptor` it finds and stops.
// A reader resting below the first day group is therefore never captured, so
// nothing corrects the rows that land above them.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/activity_list_view.dart';

import 'activity_incremental_refresh_test.dart' show activityScroll;
import 'support/activity_list_harness.dart';
import 'support/live_frame_stability.dart';

/// Twelve conversations per day over five days, newest day first, so the list
/// builds five day groups and a reader can rest below the first one.
const _perDay = 12;
const _days = 5;

List<Map<String, dynamic>> _inbox() => [
  for (var i = 0; i < _perDay * _days; i++) dayRow(i, day: 10 - i ~/ _perDay),
];

/// A row's list key, not the keys of the widgets inside it.
bool _isRowKey(String key) => key.startsWith('channel:');

void main() {
  testWidgets('a live message above a resting reader keeps their rows in '
      'place when they rest below the first day group', (t) async {
    final (client, w) = activityFixture();
    addTearDown(() async {
      await t.pumpWidget(const SizedBox());
      w.dispose();
      await client.dispose();
    });
    w.inbox = _inbox();
    await mountActivity(t, w, desktop);
    final scroll = activityScroll(t);

    // The reader scrolls down past the first day group and stops. Far enough
    // that the first group's rows are all out of the viewport.
    scroll.position.jumpTo(1600);
    await t.pumpAndSettle();

    final surface = ListSurface(
      position: () => scroll.position,
      rows: () =>
          paintedRows(t, of: find.byType(ActivityListView), where: _isRowKey),
    );
    final resting = surface.rows();
    expect(
      resting.keys.every((k) => int.parse(k.split(':ch')[1]) >= _perDay),
      true,
      reason:
          'the reader must be resting below the first day group, '
          'and saw $resting',
    );

    final watch = LiveFrameWatch(t, surface);
    // A burst of the frames a resting reader really gets. Each one may reorder
    // the list, because each is a server change; none may move the reader.
    var live = 0;
    void message(int channel, String at) => client.emit('message:new', {
      'id': 'live-${++live}',
      'channelId': 'ch$channel',
      'seq': 5000 + live,
      'content': 'Something recent',
      'senderId': 'carol',
      'senderType': 'user',
      'senderName': 'Carol',
      'createdAt': at,
    });

    // A conversation at the bottom of the list says something recent, so the
    // server moves it above the reader. The reader asked for none of this.
    await watch.land(
      'a live message promotes an off-screen conversation',
      Pinning.rows,
      () => message(_perDay * _days - 2, '2026-10-10T13:00:00Z'),
    );
    // A second one, into a day group of its own above the reader.
    await watch.land(
      'a live message opens a new day group above the reader',
      Pinning.rows,
      () => message(_perDay * _days - 3, '2026-10-12T09:00:00Z'),
    );
    // An edit of a row the reader cannot see.
    await watch.land('a live edit above the reader', Pinning.rows, () {
      client.emit('message:updated', {
        'id': 'm0',
        'channelId': 'ch0',
        'content': 'Edited where the reader cannot see it',
      });
    });
    // The reader's own read state changes elsewhere, which reorders nothing.
    await watch.land('a read-state change', Pinning.rows, () {
      client.emit('channel:read', {'channelId': 'ch1', 'unreadCount': 0});
    });
    watch.expectSteady();

    // The order the reader can see is the order they had: the frames landed
    // above them, and none of them reordered what is under their eyes.
    expect(
      (surface.rows().entries.toList()
            ..sort((a, b) => a.value.top.compareTo(b.value.top)))
          .map((e) => e.key)
          .toList(),
      (resting.entries.toList()
            ..sort((a, b) => a.value.top.compareTo(b.value.top)))
          .map((e) => e.key)
          .toList(),
      reason: 'the rows the reader can see keep their order',
    );
  });
}
