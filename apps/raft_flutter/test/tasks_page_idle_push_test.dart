// The idle-push rule for the Tasks list (#396): the reader is resting at a mid
// position of their task list, touches nothing, and live task frames land. The
// list is ordered "Recently updated" by default, so a live update to a task
// below the reader moves that task to the top of the list, which is allowed.
// The rows under the reader's eyes must still keep their painted place.
//
// SKIPPED: this reproduces a real jump that is not fixed yet. Measured on
// `cindy/jump-sweep-396`: every visible task row moves down 58px (one row) and
// stays there.
//
// It is the same fault as the sidebar's (sidebar_idle_push_test.dart), and the
// two want one fix, not two. A reading anchor is mounted in exactly one place
// in the app, `resource_view.dart`'s Activity/Saved list, so every other list
// that a server change can reorder has nothing correcting the rows that land
// above the reader.
//
// Making the existing anchor generic needs one thing it cannot do today: find
// a visible row's key. `ResourceListUpdates._capture` reverse-engineers the
// key from the child's index inside its sliver, which forces it to know the
// list's grouping and its separator parity. A row that declares its own key to
// the anchor controller as it lays out would drop both assumptions and serve
// the sidebar, Tasks and the Activity list alike. Un-skip this test with that
// fix.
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
    // known: a proven jump, not fixed yet; the Tasks list has no reading
    // anchor. The note at the top of this file has the measurement.
  }, skip: true);
}
