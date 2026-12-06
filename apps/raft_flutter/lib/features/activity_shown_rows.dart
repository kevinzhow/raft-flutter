// The order the Activity list shows its rows in (ActivitySurfaceOrder), and
// its day groups, kept per row so a resize or one live event does not read the
// whole window again (activity_row_key_work_test,
// activity_incremental_work_test).

import '../data/activity_object_rows.dart';
import '../data/source_time_formatter.dart';
import 'activity_day_groups.dart';
import 'activity_surface_order.dart';

class _RowFacts {
  _RowFacts({required this.supported});
  final bool supported;
}

class ActivityShownRows {
  static final _facts = Expando<_RowFacts>();

  static bool _supported(Map<String, dynamic> row) =>
      (_facts[row] ??= _RowFacts(
        supported: !isActivityObjectRow(row) || isArtifactActivityRow(row),
      )).supported;

  List<Map<String, dynamic>>? _base, _ordered;
  int? _revision;

  /// [rows] in [order] (newest surfaced first, stable, rows with no time
  /// last): [rows] itself when it already is. A new row [order] holds back
  /// is left out until it applies.
  List<Map<String, dynamic>> order(
    List<Map<String, dynamic>> rows,
    ActivitySurfaceOrder order,
  ) {
    if (identical(rows, _base) && _revision == order.revision) {
      return _ordered!;
    }
    final shown = rows.every((row) => _supported(row) && !order.held(row))
        ? rows
        : rows.where((row) => _supported(row) && !order.held(row)).toList();
    DateTime? previous;
    var unreadable = false, sorted = true;
    for (final row in shown) {
      final at = order.sortTime(row);
      if (at == null) {
        unreadable = true;
      } else if (unreadable || (previous != null && at.isAfter(previous))) {
        sorted = false;
        break;
      } else {
        previous = at;
      }
    }
    _base = rows;
    _revision = order.revision;
    return _ordered = sorted
        ? shown
        : sortActivityRowsByTime(shown, timeOf: order.sortTime);
  }

  List<Map<String, dynamic>>? _groupRows;
  Object? _groupStamp;
  List<ActivityDayGroup>? _groups;
  final _days = <DateTime, String>{};
  Object? _daysStamp;

  /// [groupActivityRowsByDay] of the [rows] [order] returned, by the time each
  /// sorts by, remembered while the rows and the formatter's person and day
  /// stay. [stamp] says which person (zone, locale, clock format).
  List<ActivityDayGroup> groups(
    List<Map<String, dynamic>> rows, {
    required ActivitySurfaceOrder order,
    required SourceTimeFormatter formatter,
    required DateTime now,
    required Object stamp,
  }) {
    final today = formatter.dayKey(now);
    final key = (stamp, today, order.revision);
    if (identical(rows, _groupRows) && _groupStamp == key) return _groups!;
    if (_daysStamp != stamp) {
      _days.clear();
      _daysStamp = stamp;
    }
    final groups =
        <String, ({String label, List<Map<String, dynamic>> rows})>{};
    for (final row in rows) {
      final at = order.sortTime(row);
      final raw = at == null ? '' : _days[at] ??= formatter.dayKey(at);
      final day = raw.compareTo(today) > 0 ? today : raw;
      final group = groups.putIfAbsent(
        day,
        () => (
          label: at == null
              ? ''
              : formatter.dayLabel(at.isAfter(now) ? now : at, now: now),
          rows: <Map<String, dynamic>>[],
        ),
      );
      group.rows.add(row);
    }
    _groupRows = rows;
    _groupStamp = key;
    return _groups = [
      for (final e in groups.entries)
        ActivityDayGroup(day: e.key, label: e.value.label, rows: e.value.rows),
    ];
  }
}
