import 'tasks_page_model.dart';
import 'tasks_page_params.dart';
import 'tasks_page_store.dart';

/// Web reopens Tasks with a new recent-done cutoff. Keep the previous cutoff
/// on screen until the new counts and any visible dated lanes are ready.
class TasksPageRecentHistory {
  TasksPageRecentHistory(this.store, this.visit) {
    // A page mounted while another still is (a layout change) continues that
    // visit, with the refresh it has in flight.
    if (visit.visited && visit.pages == 0) {
      final next = store.newDoneSince();
      if (next != visit.doneSince) visit.refreshing = next;
    }
    visit.visited = true;
    visit.pages += 1;
  }

  final TasksPageStore store;
  final TasksPageVisitState visit;

  bool get refreshing => visit.refreshing != null;
  TasksPageParams get _params => visit.params;

  TasksCountsPlan _planAt(String cutoff) =>
      TasksCountsPlan(_params.tab, _params.view, _params.filters, cutoff);

  TasksCountsPlan get plan => _planAt(visit.doneSince);

  void watch({bool? shown}) => store.watchPlan(
    _planAt(visit.refreshing ?? visit.doneSince),
    shown: shown,
  );

  void scopeChanged() {
    final previous = visit.doneSince;
    final abandoned = visit.refreshing;
    visit.refreshing = null;
    visit.doneSince = store.newDoneSince();
    watch();
    if (previous != visit.doneSince) store.evictCompletedSince(previous);
    if (abandoned != null && abandoned != visit.doneSince) {
      store.evictCompletedSince(abandoned);
    }
  }

  void _dropRefresh() {
    final cutoff = visit.refreshing;
    if (cutoff == null) return;
    visit.refreshing = null;
    store.evictCompletedSince(cutoff);
  }

  /// The page goes. Only the last page to go takes the store off screen and
  /// drops the refresh left unfinished: a page still mounted is showing it.
  /// A page of a visit the store has since replaced leaves it alone.
  void leave() {
    visit.pages -= 1;
    if (visit.pages > 0 || !store.holds(visit)) return;
    store.setShown(false);
    _dropRefresh();
  }

  String? settle() {
    final cutoff = visit.refreshing;
    if (cutoff == null || !store.shown) return null;
    final next = _planAt(cutoff);
    final entries = [
      for (final filters in next.wantedIn(store.counts))
        if (filters.completedSince != null || filters.mineDoneSince != null)
          store.counts[filters.key],
    ];
    if (entries.any((entry) => entry?.failed == true)) {
      _dropRefresh();
      watch();
      return null;
    }
    if (entries.any((entry) => entry?.data == null)) return null;

    if (_params.tab == TasksPageTab.mine &&
        _params.view == TasksPageView.list) {
      final lanes = mineSectionLanes(
        MineSection.started,
        _params.filters,
        _params.sort,
        cutoff,
      );
      final count = store.countsOf(next).sections?[MineSection.started];
      if (count != 0 &&
          lanes.any((lane) => lane.filters.completedSince != null)) {
        final view = store.laneView(lanes);
        if (view.failed) {
          _dropRefresh();
          watch();
          return null;
        }
        if (!view.loaded) {
          store.settleLanes(lanes, count: count);
          return null;
        }
      }
    }

    final previous = visit.doneSince;
    visit.doneSince = cutoff;
    visit.refreshing = null;
    return previous;
  }
}
