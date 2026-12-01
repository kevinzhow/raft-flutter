import '../data/resource_row_reconcile.dart' show activityScopeId;
import '../data/workspace_controller.dart';
import 'marked_unread_sync.dart';

bool activityRowMarkedUnread(WorkspaceController w, Map row) {
  MarkedUnreadSync.of(w);
  return w.conversationReads.marks.contains(activityScopeId(row));
}

bool activityRowShowsUnread(WorkspaceController w, Map row) =>
    (row['unreadCount'] as num? ?? 0) > 0 || activityRowMarkedUnread(w, row);
