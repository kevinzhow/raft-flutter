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
}
