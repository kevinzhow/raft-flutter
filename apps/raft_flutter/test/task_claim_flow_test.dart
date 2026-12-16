import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/task_status_request.dart';

Map<String, dynamic> row(
  String id,
  String status, {
  String? claimedById,
  int number = 1,
}) => {
  'id': id,
  'taskNumber': number,
  'title': 'Task $id',
  'channelId': 'c1',
  'channelName': 'General',
  'channelType': 'channel',
  'status': status,
  'claimedById': claimedById,
  'claimedByType': claimedById == null ? null : 'user',
  'claimedByName': claimedById == null ? null : 'Alice',
  'createdByType': 'user',
  'createdById': 'alice',
  'createdByName': 'Alice',
};

class TaskPageWorkspace extends WorkspaceController {
  TaskPageWorkspace(super.client);
  late List<Map<String, dynamic>> tasks;
  @override
  Future<void> refreshUnread() async {}
  @override
  Future<dynamic> query(String path, {Map<String, dynamic>? query}) async {
    if (path != '/tasks/channel/c1') return [];
    final status = query?['status'];
    return {
      'tasks': [
        for (final t in tasks)
          if (status == null || t['status'] == status) Map.of(t),
      ],
      'next_cursor': null,
    };
  }
}

void main() {
  test('only an unheld todo task moving to in_progress is a claim', () {
    expect(taskStatusRequest(row('t', 'todo'), 'in_progress'), (
      path: '/tasks/t/claim',
      data: null,
    ));
    // An empty holder id is no holder (the Web check is a falsy test).
    expect(
      taskStatusRequest(row('t', 'todo', claimedById: ''), 'in_progress'),
      (path: '/tasks/t/claim', data: null),
    );
    for (final other in [
      taskStatusRequest(row('t', 'todo', claimedById: 'bob'), 'in_progress'),
      taskStatusRequest(row('t', 'todo'), 'in_review'),
      taskStatusRequest(row('t', 'todo'), 'closed'),
      taskStatusRequest(row('t', 'closed'), 'in_progress'),
      taskStatusRequest(row('t', 'done'), 'in_progress'),
      taskStatusRequest(row('t', 'in_review'), 'in_progress'),
    ]) {
      expect(other.path, '/tasks/t/status');
    }
    expect(
      taskStatusRequest(
        row('t', 'todo', claimedById: 'bob'),
        'in_progress',
      ).data,
      {'status': 'in_progress'},
    );
  });
  // The channel board this file also drove is gone (a channel's Tasks is the
  // compact ChannelTasksPanel, Web v1.63). The claim on the server Tasks page
  // board: tasks_board_view_test ('an unassigned todo task dropped on In
  // progress is the claim', 'moves in place, and a todo task nobody holds is
  // the claim').
}
