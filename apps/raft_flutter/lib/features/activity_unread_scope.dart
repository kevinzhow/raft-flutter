import '../data/activity_row_window.dart';
import '../data/activity_unread_snapshot.dart';
import '../data/inbox_in_place_unread.dart';
import '../data/resource_row_reconcile.dart'
    show activityFrontier, ActivityLiveFrontier;
import '../data/source_activity_unread_store.dart';
import '../data/workspace_controller.dart';
import 'activity_rollout_flags.dart';
import 'resource_authority_cache.dart';

export '../data/source_activity_unread_store.dart'
    show SourceActivityUnreadStore;

SourceActivityUnreadStore workspaceActivityUnread(WorkspaceController w) {
  ActivityRolloutFlags.of(w);
  return w.services.activityUnread;
}

bool isActivityMuted(
  Map<String, dynamic> row,
  WorkspaceController workspace,
  ResourceAuthorityCache authority,
) => authority.activityMuted(
  row,
  channels: workspace.channels,
  dms: workspace.dms,
);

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

  /// Advances a visible row or restores its retained read copy.
  ({ActivityRowAdvance update, bool revived})? advance(
    List<Map<String, dynamic>> rows,
    Map message, {
    required WorkspaceController workspace,
    required SourceActivityUnreadStore? inbox,
    required ResourceAuthorityCache authority,
    required bool newestFirst,
    required String? view,
    required Map<String, ActivityLiveFrontier> frontiers,
    required DateTime now,
  }) {
    final window = ActivityRowWindow.from(rows);
    final live = inbox?.liveUnreadOf(message);
    final peopleActivityRows =
        ActivityRolloutFlags.peek(workspace)?.peopleActivityRows ??
        inbox?.peopleActivityRows ??
        false;
    final listed = window.advance(
      message,
      // A followed thread's Activity advances independent of its parent's
      // mute. Its displayed row still uses the parent's quiet styling.
      muted: (row) =>
          (row['kind'] != 'thread' || row['isFollowing'] == false) &&
          isActivityMuted(row, workspace, authority),
      newestFirst: newestFirst,
      live: live,
      viewer: workspace.client.signedIn ? workspace.client.user?.id : null,
      peopleActivityRows: peopleActivityRows,
    );
    final next =
        listed ??
        _revive(
          window,
          message,
          inbox,
          live: live,
          peopleActivityRows: peopleActivityRows,
          view: view,
          serverId: workspace.server?.id,
        );
    if (next == null) return null;
    final key = next.key, frontier = activityFrontier(next.row);
    if (key != null && frontier != null) {
      frontiers[key] = (seq: frontier, until: now.add(InboxInPlaceUnread.hold));
    }
    final revived = listed == null;
    if (revived) snapshots.forgetUnreadAgain([next.row]);
    return (update: next, revived: revived);
  }

  /// An unfiltered newest-first Unread list can revive a read copy it kept
  /// during this visit. The session still checks conversation admission.
  ActivityRowAdvance? _revive(
    ActivityRowWindow window,
    Map message,
    SourceActivityUnreadStore? inbox, {
    required String? view,
    required String? serverId,
    required LiveUnread? live,
    required bool peopleActivityRows,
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
      peopleActivityRows: peopleActivityRows,
      allowed: inbox.canReviveUnreadRow,
    );
  }
}
