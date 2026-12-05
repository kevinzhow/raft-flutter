// The idle-push rule for the Tasks board (#396): the reader is resting
// part-way down one column, touches nothing, and live task frames land. The
// board is ordered "Recently updated" like the list, so a live update to a
// task below the reader moves that card to the top of its column, which is
// allowed. The cards under the reader's eyes must keep their painted place.
//
// Each column scrolls on its own, so each one holds its own reading anchor.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/live_frame_stability.dart';
import 'support/tasks_page_harness.dart';

const _first = 100, _last = 140;

/// Task [number], todo, with an activity time of its own so "Recently
/// updated" puts the highest number at the top of the column.
Map<String, dynamic> _task(int number) => pageTask(
  'task-$number',
  claimedBy: meId,
  activityAt: DateTime.utc(
    2026,
    11,
    1,
  ).add(Duration(minutes: number)).toIso8601String(),
);

bool _isCardKey(String key) => key.startsWith('task-board-draggable-task-');

void main() {
  testWidgets('a live task update above a resting board reader keeps their '
      'cards in place', (t) async {
    final (w, _) = (await t.runAsync(
      () =>
          tasksFixture(tasks: [for (var n = _first; n < _last; n++) _task(n)]),
    ))!;
    addTearDown(w.dispose);
    await mountPage(t, w, size: const Size(1600, 900));
    addTearDown(() async {
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(const Duration(seconds: 1));
    });
    await t.tap(find.byKey(const Key('tasks-page-view-board')));
    await settleTasks(t);

    // The Todo column, which holds every task here, read through one of its
    // own cards: its scroll state outlives a rebuild, its `Scrollable` does
    // not. Its `DragTarget` is the one box with only this column's viewport.
    final column = find.byKey(const ValueKey('task-drop-todo'));
    expect(column, findsOneWidget);
    final anyCard = find
        .byKey(const ValueKey('task-board-draggable-task-${_last - 2}'))
        .first;
    expect(anyCard, findsOneWidget);
    final scrollable = Scrollable.of(t.element(anyCard));

    // The reader scrolls down the column and stops.
    scrollable.position.jumpTo(400);
    await t.pumpAndSettle();

    final surface = ListSurface(
      position: () => scrollable.position,
      rows: () => paintedRows(t, of: column, where: _isCardKey),
    );
    final resting = surface.rows();
    expect(
      resting.length,
      greaterThan(1),
      reason: 'the reader must be resting on a column of cards',
    );
    expect(
      resting.keys.contains('task-board-draggable-task-${_last - 1}'),
      false,
      reason: 'the reader must have scrolled past the top of the column',
    );

    final watch = LiveFrameWatch(t, surface);
    // A card well below the reader gets activity, so "Recently updated" puts
    // it at the top of the column, above everything the reader can see.
    await watch.land(
      'a live task update promotes a card from below the reader',
      Pinning.rows,
      () {
        (w.client as TasksClient).emit('task:updated', {
          'serverId': 's1',
          'task': pageTask(
            'task-${_first + 2}',
            claimedBy: meId,
            activityAt: '2026-12-01T00:00:00.000Z',
          ),
        });
      },
    );
    watch.expectSteady();
  });
}
