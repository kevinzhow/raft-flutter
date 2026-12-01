import 'package:flutter/foundation.dart';

import 'tasks_page_model.dart';
import 'tasks_page_store.dart';

const selectAllPage = 500;

const selectAllMax = 2000;

List<String> selectionRun(List<String> order, String? from, String to) {
  final end = order.indexOf(to);
  final start = from == null ? -1 : order.indexOf(from);
  if (start < 0 || end < 0) return [to];
  return order.sublist(
    start < end ? start : end,
    (start < end ? end : start) + 1,
  );
}

class TaskSelection extends ChangeNotifier {
  // ignore: prefer_initializing_formals
  TaskSelection({String scope = ''}) : _scope = scope;

  String _scope;
  Set<String> _ids = const {};
  String? _anchor, _lastPicked;

  String get scope => _scope;
  Set<String> get selected => _ids;
  bool get selecting => _ids.isNotEmpty;
  bool isSelected(String id) => _ids.contains(id);

  String? get lastPicked => _lastPicked;

  void setScope(String scope) {
    if (scope == _scope) return;
    _scope = scope;
    final had = _ids.isNotEmpty;
    _ids = const {};
    _anchor = _lastPicked = null;
    if (had) notifyListeners();
  }

  void select(String id, {bool range = false, List<String> order = const []}) {
    final anchor = _anchor;
    if (range && anchor != null) {
      _ids = {..._ids, ...selectionRun(order, anchor, id)};
    } else {
      _ids = _ids.contains(id) ? ({..._ids}..remove(id)) : {..._ids, id};
    }
    _anchor = _lastPicked = id;
    notifyListeners();
  }

  void clear() {
    _anchor = null;
    _set(const {});
  }

  void setAll(Iterable<String> ids) => _set({...ids});

  void add(Iterable<String> ids) => _set({..._ids, ...ids});

  void remove(Iterable<String> ids) => _set({..._ids}..removeAll(ids));

  void _set(Set<String> next) {
    if (setEquals(next, _ids)) return;
    _ids = next;
    notifyListeners();
  }
}

@immutable
class SelectAllRead {
  const SelectAllRead({
    required this.ids,
    required this.complete,
    required this.capped,
  });

  final List<String> ids;
  final bool complete;
  final bool capped;
}

Future<SelectAllRead> readAllLaneTaskIds(
  TasksPageStore store,
  List<LaneSpec> lanes, {
  int max = selectAllMax,
}) async {
  final ids = <String>[];
  final seen = <String>{};
  SelectAllRead stopped({bool capped = false}) =>
      SelectAllRead(ids: ids, complete: false, capped: capped);
  for (final lane in lanes) {
    String? cursor;
    do {
      final ServerTaskPage? page;
      try {
        page = await store.readPage(
          lane,
          limit: selectAllPage,
          cursor: cursor,
          detail: LaneDetail.summary,
        );
      } catch (_) {
        return stopped();
      }
      if (page == null) return stopped();
      for (final task in page.tasks) {
        final id = task['id'] as String;
        if (seen.contains(id)) continue;
        if (ids.length >= max) return stopped(capped: true);
        seen.add(id);
        ids.add(id);
      }
      cursor = page.tasks.isNotEmpty ? page.nextCursor : null;
    } while (cursor != null);
  }
  return SelectAllRead(ids: ids, complete: true, capped: false);
}
