import '../data/workspace_controller.dart';
import 'management_support.dart';

const feedbackUnreadSnapshotKey = 'settings:feedback-unread';

int cachedFeedbackUnread(WorkspaceController w) =>
    readPageSnapshot(w, feedbackUnreadSnapshotKey)?['count'] as int? ?? 0;

Future<int?> fetchFeedbackUnread(WorkspaceController w) async {
  if (w.server == null || w.client.user == null) return null;
  final identity = pageIdentity(w);
  try {
    final page = await w.client.get(
      '/product-feedback/tickets',
      query: {'limit': 1},
    );
    final unread = page is Map ? page['unread_total'] : null;
    if (identity != pageIdentity(w) || unread is! int) return null;
    final count = unread < 0 ? 0 : unread;
    writePageSnapshot(w, feedbackUnreadSnapshotKey, identity, {'count': count});
    return count;
  } catch (_) {
    return null;
  }
}
