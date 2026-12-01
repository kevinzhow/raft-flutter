import '../data/rw_freshness.dart';
import '../data/workspace_controller.dart';

final _bound = Expando<RwFreshnessStore>();

RwFreshnessStore rwFreshnessOf(WorkspaceController w) => _bound[w] ??= () {
  final store = RwFreshnessStore.acquire(w.client);
  Future<void> inbox() async {
    final store = w.activityUnreadIfBound;
    if (store != null && store.hasAcceptedWindow) await store.refresh();
  }

  final refetch = <RwSurface, Future<void> Function()>{
    RwSurface.unread: w.refreshUnread,
    RwSurface.followed: w.followedThreads.refresh,
    RwSurface.inbox: inbox,
  };
  refetch.forEach(store.register);
  store.visible = () => w.foreground;
  void resumed() {
    if (w.foregroundChanges.value) store.nudge();
  }

  w.foregroundChanges.addListener(resumed);
  w.services.disposeWithSession(() {
    w.foregroundChanges.removeListener(resumed);
    refetch.forEach(store.unregister);
    store.release();
  });
  return store;
}();
