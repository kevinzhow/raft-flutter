import '../data/activity_row_window.dart';
import '../data/activity_unread_snapshot.dart';
import '../data/inbox_in_place_unread.dart';
import '../data/source_activity_unread_store.dart';
import '../data/workspace_controller.dart';

/// The Unread snapshot and the Activity visit of one workspace (Web keeps them
/// as module state): the list remounts when the preview opens or closes, so
/// neither can belong to the list's State.
class ActivityUnreadScope {
  ActivityUnreadScope._();
  static final _owners = Expando<ActivityUnreadScope>();
  static ActivityUnreadScope of(WorkspaceController w) =>
      _owners[w] ??= ActivityUnreadScope._();

  final snapshots = ActivityUnreadSnapshotStore();
  final visit = ActivityVisit();

  /// An unfiltered newest-first Unread list can revive a read copy it kept
  /// during this visit. The session still checks conversation admission.
  ActivityRowAdvance? revive(
    ActivityRowWindow window,
    Map message,
    SourceActivityUnreadStore? inbox, {
    required String? view,
    required String? serverId,
    required LiveUnread? live,
  }) {
    if (view != SourceActivityUnreadStore.unreadInboxView || inbox == null) {
      return null;
    }
    final kept = snapshots.keptConversation(
      message['channelId'],
      serverId: serverId,
      visit: visit.current,
    );
    return window.revive(
      message,
      kept,
      live: live,
      allowed: inbox.canReviveUnreadRow,
    );
  }
}
