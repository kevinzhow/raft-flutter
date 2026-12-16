import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/task_board_reconcile.dart';

import 'support/channel_task_fixture.dart' show taskRow;

void main() {
  // A channel's own tasks: the workspace Tasks page is the new page now
  // (tasks_page_test), and this list is the one Web sorts by number within
  // each status (ChannelTasksPanel.tsx:88).
  test(
    'sortedLane orders newest task number first and reuses sorted lanes',
    () {
      final sorted = [taskRow(9, 'todo'), taskRow(5, 'todo')];
      expect(identical(sortedLane(sorted), sorted), isTrue);
      expect(
        sortedLane([taskRow(3, 'todo'), taskRow(9, 'todo'), taskRow(5, 'todo')])
            .map((t) => t['taskNumber']),
        [9, 5, 3],
      );
    },
  );

  // Moved from task_snapshot_navigation_test (the channel board it covered is gone;
  // these helpers still back message_task_cache, server_task_window and the
  // Tasks page store).
  group('task window helpers', () {
    test('partial facts never clobber known fields', () {
      final merged = mergeTaskFields(
        {'id': 't', 'title': 'A', 'descriptionPreview': 'old', 'x': 1},
        {'id': 't', 'title': 'B', 'description': 'full'},
      );
      expect(merged, {'id': 't', 'title': 'B', 'description': 'full', 'x': 1});
    });
    test(
      'a revalidated window keeps rows pushed past it and the loaded tail',
      () {
        final current = [for (var n = 10; n > 0; n--) taskRow(n, 'todo')];
        final fetched = [for (var n = 11; n > 6; n--) taskRow(n, 'todo')];
        final result = reconcileTaskWindow(
          fetched: fetched,
          current: current,
          fetchedCursor: '5',
          currentCursor: '10',
          window: 5,
          fetchedIds: {for (final row in fetched) row['id']},
        );
        expect(result.rows.map((t) => t['taskNumber']), [
          11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1, //
        ]);
        expect(identical(result.rows[1], current[0]), isTrue);
        expect(result.cursor, '10');
      },
    );
  });
}
