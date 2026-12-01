import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';

import '../../data/resource_row_reconcile.dart' show rowDeepEquals;
import '../../data/task_board_reconcile.dart' show mergeTaskFields;
import '../../data/workspace_controller.dart';
import '../server_task_scope.dart';
import 'tasks_page_model.dart';
import 'tasks_page_params.dart';

typedef TasksQuery = Future<dynamic> Function(
  String path,
  Map<String, dynamic> query,
);

const countsRefreshMinInterval = Duration(seconds: 10);

const countsAttempts = 3;
const countsRetryBase = Duration(seconds: 1);

const serverPageMax = 500;

const _liveChangesCap = 2000;

@immutable
class ServerTaskPage {
  const ServerTaskPage(this.tasks, this.nextCursor);
  final List<Map<String, dynamic>> tasks;
  final String? nextCursor;
}

@immutable
class CountsEntry {
  const CountsEntry({
    this.data,
    this.loading = false,
    this.revision = -1,
    this.readAt,
    this.failures = 0,
    this.failed = false,
  });

  final ServerTaskCounts? data;
  final bool loading;

  final int revision;

  final DateTime? readAt;

  final int failures;

  final bool failed;
}

@immutable
class LaneView {
  const LaneView({
    required this.tasks,
    required this.loaded,
    required this.loading,
    required this.hasMore,
    required this.failed,
  });

  final List<Map<String, dynamic>> tasks;

  final bool loaded;
  final bool loading;
  final bool hasMore;

  final bool failed;
}

class TasksPageStore extends ChangeNotifier {
  TasksPageStore({
    required this.query,
    required this.viewerId,
    this.belongs,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  static final _stores = Expando<TasksPageStore>('tasks page store');
  static final _identities = Expando<String>('tasks page identity');

  static TasksPageStore of(WorkspaceController controller) {
    final source = controller.presentationSource ?? controller;
    final store = _stores[source] ??= TasksPageStore(
      query: (path, query) => source.query(path, query: query),
      viewerId: () => source.client.user?.id,
      belongs: (task) => serverTaskBelongs(source, task),
    );
    final identity = serverTaskIdentity(source);
    final seen = _identities[source];
    if (seen != null && seen != identity) store._resetAll();
    _identities[source] = identity;
    return store;
  }

  final TasksQuery query;
  final String? Function() viewerId;

  final bool Function(Map<String, dynamic> task)? belongs;
  final DateTime Function() _now;

  TasksPageVisitState? _visit;

  TasksPageVisitState visit({
    required String? serverId,
    required String? userId,
  }) => _visit ??= TasksPageVisitState(
    TasksPageParams(serverId: serverId, userId: userId),
    newDoneSince(),
  );

  String newDoneSince() => recentDoneSince(_now());

  final Map<String, Map<String, dynamic>> knownById = {};
  final Map<String, LaneRead> lanes = {};
  final Map<String, CountsEntry> counts = {};

  final Map<String, bool> collapsed = {};

  int liveRevision = 0;

  bool get shown => _shown;
  bool _shown = true;

  int _generation = 0;
  int _liveSequence = 0;
  final Map<String, int> _liveChanges = {};
  final List<int> _firstReadsInFlight = [];
  int _pageLoads = 0;
  final Set<String> _touched = {};
  List<ServerTaskFilters> _watched = const [];
  final Map<String, Timer> _timers = {};
  final Set<Timer> _retries = {};
  bool _disposed = false;

  int get currentLiveSequence => _liveSequence;

  int liveChangeOf(String taskId) => _liveChanges[taskId] ?? 0;

  void _noteLive(String taskId) {
    if (_pageLoads > 0) _touched.add(taskId);
    _liveSequence += 1;
    _liveChanges.remove(taskId);
    _liveChanges[taskId] = _liveSequence;
    if (_liveChanges.length > _liveChangesCap) {
      _liveChanges.remove(_liveChanges.keys.first);
    }
  }

  void _pruneLiveChanges(int? sequence) {
    if (sequence == null) {
      _liveChanges.clear();
      return;
    }
    _liveChanges.removeWhere((_, at) => at <= sequence);
  }

  void _pruneCovered() {
    final starts = [
      for (final read in lanes.values)
        if (read.loaded) read.readSequence,
      ..._firstReadsInFlight,
    ];
    _pruneLiveChanges(starts.isEmpty ? null : starts.reduce(_min));
  }

  static int _min(int a, int b) => a < b ? a : b;

  Map<String, dynamic> _merged(
    Map<String, dynamic> existing,
    Map<String, dynamic> incoming,
  ) {
    final merged = mergeTaskFields(existing, incoming);
    final was = DateTime.tryParse('${existing['activityAt'] ?? ''}');
    final next = DateTime.tryParse('${incoming['activityAt'] ?? ''}');
    if (was != null && next != null && was.isAfter(next)) {
      merged['activityAt'] = existing['activityAt'];
    }
    return rowDeepEquals(existing, merged) ? existing : merged;
  }

  void applyLive(Map<String, Map<String, dynamic>?> patches) {
    if (patches.isEmpty) return;
    for (final MapEntry(key: id, value: incoming) in patches.entries) {
      _noteLive(id);
      liveRevision += 1;
      final existing = knownById[id];
      final next = incoming == null
          ? null
          : existing == null
          ? Map<String, dynamic>.from(incoming)
          : _merged(existing, incoming);
      if (next == null || belongs?.call(next) == false) {
        knownById.remove(id);
      } else {
        knownById[id] = next;
      }
    }
    _changed();
  }

  void applyWritten(Map<String, dynamic> task) {
    final id = task['id'];
    if (id is String) applyLive({id: task});
  }

  void removeTask(String id) => applyLive({id: null});

  void patchRow(String id, Map<String, dynamic> fields) {
    final existing = knownById[id];
    if (existing == null) return;
    knownById[id] = _merged(existing, fields);
    notifyListeners();
  }

  Future<ServerTaskPage?> readPage(
    LaneSpec lane, {
    required int limit,
    String? cursor,
    LaneDetail? detail,
  }) async {
    final generation = _generation;
    _pageLoads += 1;
    try {
      final data = await query(
        '/tasks/server',
        lane.filters.pageParams(
          sort: lane.sort,
          limit: limit,
          detail: detail ?? lane.detail,
          cursor: cursor,
        ),
      );
      if (generation != _generation) return null;
      final body = data is Map ? data : const {};
      final tasks = <Map<String, dynamic>>[
        if (body['tasks'] is List)
          for (final raw in body['tasks'] as List)
            if (raw is Map && raw['id'] is String)
              Map<String, dynamic>.from(raw),
      ];
      for (final task in tasks) {
        final id = task['id'] as String;
        if (_touched.contains(id)) continue;
        final existing = knownById[id];
        knownById[id] = existing == null ? task : _merged(existing, task);
      }
      final next = body['next_cursor'];
      return ServerTaskPage(tasks, next is String ? next : null);
    } finally {
      _pageLoads -= 1;
      if (_pageLoads == 0) _touched.clear();
    }
  }

  Future<void> loadLanePage(
    LaneSpec lane, {
    bool restart = false,
    List<String>? checkedIds,
    int? syncedCount,
  }) async {
    final current = lanes[lane.key] ?? const LaneRead();
    if (current.loading ||
        (!restart && current.loaded && current.nextCursor == null)) {
      return;
    }
    final generation = _generation;
    final firstPage = restart || !current.loaded;
    final sequence = _liveSequence;
    if (firstPage) _firstReadsInFlight.add(sequence);
    final marked = current.copyWith(
      checkedIds: checkedIds == null
          ? null
          : {...current.checkedIds, ...checkedIds}.toList(),
      syncedCount: syncedCount,
    );
    final reading = marked.copyWith(loading: true, failed: false);
    lanes[lane.key] = reading;
    bool currentRead() =>
        generation == _generation && identical(lanes[lane.key], reading);
    _changed(counts: false);
    LaneRead startOver() => LaneRead(
      checkedIds: marked.checkedIds,
      syncedCount: marked.syncedCount,
    );
    try {
      final page = await readPage(
        lane,
        limit: restart
            ? current.ids.length.clamp(lanePageSize, serverPageMax).toInt()
            : lanePageSize,
        cursor: firstPage ? null : current.nextCursor,
      );
      if (!currentRead()) return;
      if (page == null) {
        lanes[lane.key] = startOver();
        _changed(counts: false);
        return;
      }
      final previous = lanes[lane.key] ?? const LaneRead();
      final ids = firstPage ? <String>[] : [...previous.ids];
      final seen = ids.toSet();
      final keys = firstPage ? <String, int>{} : {...previous.keys};
      for (final task in page.tasks) {
        final id = task['id'] as String;
        keys[id] = sortKeyOf(lane.sort, task);
        if (seen.add(id)) ids.add(id);
      }
      final last = page.tasks.isEmpty ? null : page.tasks.last;
      lanes[lane.key] = LaneRead(
        ids: ids,
        keys: keys,
        frontier: last != null
            ? Map<String, dynamic>.from(last)
            : firstPage
            ? null
            : previous.frontier,
        nextCursor: page.tasks.isNotEmpty ? page.nextCursor : null,
        loaded: true,
        readSequence: firstPage ? sequence : previous.readSequence,
        checkedIds: marked.checkedIds,
        syncedCount: marked.syncedCount,
      );
      if (firstPage) _pruneCovered();
      _changed(counts: false);
    } catch (error) {
      if (!currentRead()) return;
      final startOverNow =
          error is RaftApiException && error.status == 400 && !firstPage;
      lanes[lane.key] = startOverNow
          ? startOver()
          : (lanes[lane.key] ?? const LaneRead()).copyWith(
              loading: false,
              failed: true,
            );
      _changed(counts: false);
    } finally {
      if (firstPage) _firstReadsInFlight.remove(sequence);
    }
  }

  LaneView laneView(List<LaneSpec> group) {
    final reads = [for (final lane in group) lanes[lane.key]];
    final loaded = reads.every((r) => r?.loaded ?? false);
    return LaneView(
      tasks: mergedLaneTasks(group, reads, knownById, viewerId(), liveChangeOf),
      loaded: loaded,
      loading: reads.any((r) => r?.loading ?? false),
      hasMore: !loaded || reads.any((r) => r?.nextCursor != null),
      failed: reads.any((r) => r?.failed ?? false),
    );
  }

  void loadMore(List<LaneSpec> group) {
    for (final lane in group) {
      unawaited(loadLanePage(lane));
    }
  }

  void settleLanes(List<LaneSpec> group, {int? count, bool folded = false}) {
    if (group.isEmpty) return;
    final reads = [for (final lane in group) lanes[lane.key]];
    final view = laneView(group);
    final checked = {for (final r in reads) ...?r?.checkedIds};
    final unknown = laneUnknownIds(
      group,
      reads,
      knownById,
      viewerId(),
      liveChangeOf,
    ).where((id) => !checked.contains(id)).toList();
    final disagrees =
        view.loaded &&
        !view.hasMore &&
        count != null &&
        count != view.tasks.length &&
        reads.first?.syncedCount != count;
    if (!view.loading &&
        !folded &&
        _shown &&
        (unknown.isNotEmpty || disagrees)) {
      for (final lane in group) {
        unawaited(
          loadLanePage(
            lane,
            restart: true,
            checkedIds: unknown.isNotEmpty ? unknown : null,
            syncedCount: unknown.isEmpty ? count : null,
          ),
        );
      }
      return;
    }
    final neverRead = reads.every(
      (r) => r == null || (!r.loaded && !r.loading),
    );
    if (_shown && !folded && !view.failed && neverRead && count != 0) {
      loadMore(group);
    }
  }

  bool countsCurrent(ServerTaskFilters filters) =>
      counts[filters.key]?.revision == liveRevision;

  Future<void> loadCounts(ServerTaskFilters filters) async {
    final key = filters.key;
    final revision = liveRevision;
    final current = counts[key];
    if (current != null &&
        (current.loading ||
            current.failed ||
            (current.data != null && current.revision == revision))) {
      return;
    }
    final generation = _generation;
    final failures = current?.failures ?? 0;
    final readAt = _now();
    final reading = CountsEntry(
      data: current?.data,
      loading: true,
      revision: revision,
      readAt: readAt,
      failures: failures,
    );
    counts[key] = reading;
    bool currentRead() =>
        generation == _generation && identical(counts[key], reading);
    _changed(counts: false);
    try {
      final data = await query('/tasks/server/counts', filters.filterParams());
      if (!currentRead()) return;
      counts[key] = CountsEntry(
        data: readServerTaskCounts(data),
        revision: revision,
        readAt: readAt,
      );
    } catch (_) {
      if (!currentRead()) return;
      final failed = failures + 1;
      final data = current?.data;
      final givenUp = failed >= countsAttempts;
      final failedRead = CountsEntry(
        data: data,
        revision: givenUp && data != null ? revision : -1,
        readAt: readAt,
        failures: givenUp ? 0 : failed,
        failed: givenUp && data == null,
      );
      counts[key] = failedRead;
      if (!givenUp) {
        late final Timer retry;
        // ignore: raft_lints/avoid_unreleased_resource -- kept in _retries; reset() and dispose() cancel it
        retry = Timer(countsRetryBase * (1 << (failed - 1)), () {
          _retries.remove(retry);
          if (generation == _generation && identical(counts[key], failedRead)) {
            unawaited(loadCounts(filters));
          }
        });
        _retries.add(retry);
      }
    }
    _changed();
  }

  Future<void> retryCounts(ServerTaskFilters filters) {
    final key = filters.key;
    final current = counts[key];
    if (current != null) {
      counts[key] = CountsEntry(
        data: current.data,
        revision: -1,
        readAt: current.readAt,
      );
    }
    return loadCounts(filters);
  }

  void watchCounts(Iterable<ServerTaskFilters> wanted, {bool? shown}) {
    _shown = shown ?? _shown;
    _watched = wanted.toSet().toList();
    _scheduleCounts();
  }

  void setShown(bool value) {
    if (_shown == value) return;
    _shown = value;
    _scheduleCounts();
  }

  void _scheduleCounts() {
    final keys = {for (final f in _watched) f.key};
    for (final key in _timers.keys.toList()) {
      if (!keys.contains(key)) _timers.remove(key)?.cancel();
    }
    for (final filters in _watched.toList()) {
      final key = filters.key;
      _timers.remove(key)?.cancel();
      final entry = counts[key];
      final busy =
          entry != null &&
          (entry.loading || entry.failures > 0 || entry.failed);
      if (!_shown || busy || entry?.revision == liveRevision) continue;
      final readAt = entry?.readAt;
      final delay = entry == null || readAt == null
          ? Duration.zero
          : _later(readAt.add(countsRefreshMinInterval).difference(_now()));
      if (delay == Duration.zero) {
        unawaited(loadCounts(filters));
      } else {
        late final Timer timer;
        // ignore: raft_lints/avoid_unreleased_resource -- kept in _timers; reset(), dispose() and _scheduleCounts cancel it
        timer = Timer(delay, () {
          if (_timers[key] == timer) _timers.remove(key);
          unawaited(loadCounts(filters));
        });
        _timers[key] = timer;
      }
    }
  }

  static Duration _later(Duration d) => d.isNegative ? Duration.zero : d;

  void setCollapsed(String name, bool value) {
    collapsed[name] = value;
    notifyListeners();
  }

  void evictCompletedSince(String since) {
    final marker = 'completed_since=${Uri.encodeQueryComponent(since)}';
    lanes.removeWhere((key, _) => key.contains(marker));
    counts.removeWhere((key, _) => key.contains(marker));
    _pruneCovered();
    _changed(counts: false);
  }

  void reset() {
    _generation += 1;
    _firstReadsInFlight.clear();
    _pruneLiveChanges(null);
    lanes.clear();
    counts.clear();
    for (final timer in [..._timers.values, ..._retries]) {
      timer.cancel();
    }
    _timers.clear();
    _retries.clear();
    notifyListeners();
    _scheduleCounts();
  }

  void _resetAll() {
    _visit?.params.dispose();
    _visit = null;
    knownById.clear();
    collapsed.clear();
    reset();
  }

  void _changed({bool counts = true}) {
    if (_disposed) return;
    notifyListeners();
    if (counts) _scheduleCounts();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _visit?.params.dispose();
    for (final timer in [..._timers.values, ..._retries]) {
      timer.cancel();
    }
    super.dispose();
  }
}

@immutable
class TasksCountsPlan {
  TasksCountsPlan(this.tab, this.view, this.filters, String doneSince)
    : mineUnfiltered = [
        assignedSectionFilters(PageFilters.none),
        ...startedSectionFilters(PageFilters.none, doneSince),
      ],
      searching = filters.query.isNotEmpty,
      viewSets = filters.query.isNotEmpty
          ? const []
          : view == TasksPageView.board
          ? boardCountsFilters(tab, filters)
          : tab == TasksPageTab.all
          ? [serverFiltersOf(filters)]
          : [
              assignedSectionFilters(filters),
              ...startedSectionFilters(filters, doneSince),
            ];

  final TasksPageTab tab;
  final TasksPageView view;
  final PageFilters filters;

  final List<ServerTaskFilters> mineUnfiltered;

  final bool searching;

  final List<ServerTaskFilters> viewSets;

  List<ServerTaskFilters> get wanted => [
    const ServerTaskFilters(),
    ...mineUnfiltered,
    ...viewSets,
  ];
}

@immutable
class TasksPageCounts {
  const TasksPageCounts({
    required this.tabs,
    required this.shown,
    required this.searching,
    required this.sections,
    required this.columns,
    required this.current,
    required this.failed,
  });

  final Map<TasksPageTab, int?> tabs;

  final int? shown;
  final bool searching;

  final Map<MineSection, int>? sections;

  final Map<String, int>? columns;

  final bool current;

  final bool failed;
}

int? _sum(Iterable<int?> values) {
  var total = 0;
  for (final v in values) {
    if (v == null) return null;
    total += v;
  }
  return total;
}

extension TasksPageCountsRead on TasksPageStore {
  TasksPageCounts countsOf(TasksCountsPlan plan) {
    ServerTaskCounts? data(ServerTaskFilters f) => counts[f.key]?.data;
    int? total(ServerTaskFilters f) => data(f)?.total;
    final slotData = [for (final f in plan.viewSets) data(f)];
    final tabs = {
      TasksPageTab.mine: _sum([for (final f in plan.mineUnfiltered) total(f)]),
      TasksPageTab.all: total(const ServerTaskFilters()),
    };
    Map<MineSection, int>? sections;
    Map<String, int>? columns;
    int? shown;
    if (plan.view == TasksPageView.board) {
      if (!slotData.contains(null) && slotData.isNotEmpty) {
        columns = {
          for (final s in boardStatuses)
            s: slotData.fold<int>(0, (sum, d) => sum + d!.statuses[s]!),
        };
        shown = boardColumns(plan.filters)
            .fold<int>(0, (t, s) => t + columns![s]!);
      }
    } else if (plan.tab == TasksPageTab.all) {
      shown = slotData.isEmpty ? null : slotData[0]?.total;
    } else if (slotData.length == 3) {
      final assigned = slotData[0]?.total;
      final started = _sum([slotData[1]?.total, slotData[2]?.total]);
      if (assigned != null && started != null) {
        sections = {
          MineSection.assigned: assigned,
          MineSection.started: started,
        };
      }
      shown = _sum([assigned, started]);
    }
    final all = [
      const ServerTaskFilters(),
      ...plan.mineUnfiltered,
      ...plan.viewSets,
    ];
    return TasksPageCounts(
      tabs: tabs,
      shown: shown,
      searching: plan.searching,
      sections: sections,
      columns: columns,
      current: all.every(countsCurrent),
      failed: plan.viewSets.any((f) {
        final e = counts[f.key];
        return e != null && e.failed && e.data == null;
      }),
    );
  }

  void retryFailedCounts(TasksCountsPlan plan) {
    for (final f in plan.wanted) {
      if (counts[f.key]?.failed ?? false) unawaited(retryCounts(f));
    }
  }
}
