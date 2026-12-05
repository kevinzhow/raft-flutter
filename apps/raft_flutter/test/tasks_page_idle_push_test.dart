// The idle-push rule for the Tasks list (#396): the reader is resting at a mid
// position of their task list, touches nothing, and live task frames land. The
// list is ordered "Recently updated" by default, so a live update to a task
// below the reader moves that task to the top of the list, which is allowed.
// The rows under the reader's eyes must still keep their painted place.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:raft_flutter/features/tasks_page/tasks_page.dart';

import 'support/live_frame_stability.dart';
import 'support/tasks_page_harness.dart';

const _first = 100, _last = 160;

/// Task [number], with an activity time of its own so "Recently updated" puts
/// the highest number at the top.
Map<String, dynamic> _task(int number) => pageTask(
  'task-$number',
  claimedBy: meId,
  activityAt: DateTime.utc(
    2026,
    11,
    1,
  ).add(Duration(minutes: number)).toIso8601String(),
);

bool _isRowKey(String key) => key.startsWith('tasks-page-row-task-');

/// A task well below the viewport gets activity, so "Recently updated" moves
/// it to the top of the list.
void _promoteFromBelow(TasksClient client) => client.emit('task:updated', {
  'serverId': 's1',
  'task': pageTask(
    'task-${_first + 2}',
    claimedBy: meId,
    activityAt: '2026-12-01T00:00:00.000Z',
  ),
});

void main() {
  testWidgets('a live task update above a resting reader keeps their rows in '
      'place', (t) async {
    final (w, _) = (await t.runAsync(
      () =>
          tasksFixture(tasks: [for (var n = _first; n < _last; n++) _task(n)]),
    ))!;
    addTearDown(w.dispose);
    await mountPage(
      t,
      w,
      size: const Size(390, 640),
      platform: TargetPlatform.android,
    );
    addTearDown(() async {
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(const Duration(seconds: 1));
    });

    // The list the reader is on, found through one of its own rows. The
    // state outlives a rebuild; the `Scrollable` widget itself does not, so
    // the rows are read through the page, which has the only viewport.
    final anyRow = find.byKey(const ValueKey('tasks-page-row-task-155'));
    expect(anyRow, findsOneWidget);
    final scrollable = Scrollable.of(t.element(anyRow));
    final list = find.byType(TasksPage);

    // The reader scrolls down their tasks and stops.
    scrollable.position.jumpTo(600);
    await t.pumpAndSettle();

    final surface = ListSurface(
      position: () => scrollable.position,
      rows: () => paintedRows(t, of: list, where: _isRowKey),
    );
    final resting = surface.rows();
    expect(
      resting.length,
      greaterThan(2),
      reason: 'the reader must be resting on a list of tasks',
    );

    final watch = LiveFrameWatch(t, surface);
    // A task well below the reader gets activity, so "Recently updated" puts
    // it at the top of the list, above everything the reader can see.
    await watch.land(
      'a live task update promotes a task from below the '
      'reader',
      Pinning.rows,
      () => _promoteFromBelow(w.client as TasksClient),
    );
    watch.expectSteady();
  });

  // The control at the other end of the list: a reader at the top is watching
  // the newest end, so a task that arrives there is theirs to see. Holding the
  // row they happen to be level with would push the arrival off the top.
  testWidgets('a task promoted while the reader is at the top of the list is '
      'shown to them', (t) async {
    final (w, _) = (await t.runAsync(
      () =>
          tasksFixture(tasks: [for (var n = _first; n < _last; n++) _task(n)]),
    ))!;
    addTearDown(w.dispose);
    await mountPage(
      t,
      w,
      size: const Size(390, 640),
      platform: TargetPlatform.android,
    );
    addTearDown(() async {
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(const Duration(seconds: 1));
    });

    final list = find.byType(TasksPage);
    final topRow = find.byKey(
      const ValueKey('tasks-page-row-task-${_last - 1}'),
    );
    expect(topRow, findsOneWidget, reason: 'the newest task is listed first');
    final position = Scrollable.of(t.element(topRow)).position;
    expect(
      position.pixels,
      position.minScrollExtent,
      reason: 'the reader has not scrolled: they are at the top',
    );

    _promoteFromBelow(w.client as TasksClient);
    await t.pumpAndSettle();

    expect(
      position.pixels,
      position.minScrollExtent,
      reason:
          'a reader at the top must be left at the top, not held on the '
          'row they were level with',
    );
    final rows = paintedRows(t, of: list, where: _isRowKey);
    final promoted = rows['tasks-page-row-task-${_first + 2}'];
    expect(
      promoted,
      isNotNull,
      reason: 'the promoted task must be in view, not above it',
    );
    final top = promoted!.top;
    expect(
      rows.values.every((row) => row.top >= top),
      true,
      reason: 'the promoted task is the first row the reader sees',
    );
  });
}
