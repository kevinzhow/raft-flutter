import '../data/activity_unread_snapshot.dart';
import '../data/workspace_controller.dart';

class ActivityUnreadScope {
  ActivityUnreadScope._();
  static final _owners = Expando<ActivityUnreadScope>();
  static ActivityUnreadScope of(WorkspaceController w) =>
      _owners[w] ??= ActivityUnreadScope._();

  final snapshots = ActivityUnreadSnapshotStore();
  final visit = ActivityVisit();
}
