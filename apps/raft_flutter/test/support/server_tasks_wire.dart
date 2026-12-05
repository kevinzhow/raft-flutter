// The Tasks page's own reads (tasks_page_store.dart): every lane is a
// `/tasks/server` read filtered by `relation` or `status`, and the numbers
// beside the lanes come from `/tasks/server/counts` under the same filters.
// A fixture that answers only the status lanes leaves the page with nothing
// to show, so it must answer both.
import 'dart:async';

import 'package:dio/dio.dart';

/// Answers `/tasks/server` and `/tasks/server/counts` from [rows], read at
/// request time so a test can change what the server holds mid-test.
/// [viewerId] is the principal the `assigned_to_me` / `created_by_me`
/// relations are about.
void serveServerTasks(
  Map<String, FutureOr<dynamic> Function(RequestOptions)> routes,
  List<Map<String, dynamic>> Function() rows, {
  String viewerId = 'alice',
}) {
  const relations = ['assigned_to_me', 'created_by_me', 'from_my_message'];
  bool inRelation(Map<String, dynamic> task, String relation) =>
      switch (relation) {
        'assigned_to_me' => task['claimedById'] == viewerId,
        'created_by_me' => task['createdById'] == viewerId,
        'from_my_message' => task['sourceMessageId'] != null,
        _ => true,
      };
  List<Map<String, dynamic>> matching(RequestOptions r) {
    final status = r.queryParameters['status'] as String?;
    final relation = r.queryParameters['relation'] as String?;
    final statuses = status?.split(',');
    return [
      for (final task in rows())
        if ((statuses == null || statuses.contains(task['status'])) &&
            (relation == null || inRelation(task, relation)))
          task,
    ];
  }

  routes['GET /tasks/server'] = (r) => {
    'tasks': matching(r),
    'next_cursor': null,
  };
  routes['GET /tasks/server/counts'] = (r) {
    final lane = matching(r);
    return {
      'counts': {
        for (final task in lane)
          '${task['status']}': lane
              .where((row) => row['status'] == task['status'])
              .length,
      },
      'relations': {
        for (final relation in relations)
          relation: rows().where((t) => inRelation(t, relation)).length,
      },
    };
  };
}
