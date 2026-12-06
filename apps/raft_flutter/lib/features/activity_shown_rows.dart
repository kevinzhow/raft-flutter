// The order the Activity list shows its rows in (ActivitySurfaceOrder), and
// its day groups, kept per row so a resize or one live event does not read the
// whole window again (activity_row_key_work_test,
// activity_incremental_work_test).

import '../data/activity_object_rows.dart';
import '../data/activity_row_window.dart';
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
    final keys = [for (final row in shown) order.sortKey(row)];
    var sorted = true;
    for (var i = 1; sorted && i < keys.length; i++) {
      sorted = compareActivitySortKeys(keys[i - 1], keys[i]) <= 0;
    }
    _base = rows;
    _revision = order.revision;
    if (sorted) return _ordered = shown;
    final indexed = [for (var i = 0; i < shown.length; i++) i]
      ..sort((a, b) {
        final byKey = compareActivitySortKeys(keys[a], keys[b]);
        return byKey != 0 ? byKey : a - b;
      });
    final ordered = [for (final i in indexed) shown[i]];
    return _ordered = _OrderedRows(ordered, [
      for (final row in ordered) order.keyOf(row),
    ]);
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

/// Rows [ActivityShownRows.order] sorted, carrying the keys the order already
/// read, so the list does not read every row again on each live message
/// (activity_incremental_work_test).
class _OrderedRows extends IndexedActivityRows {
  _OrderedRows(this._rows, List<String?> keys) : rowKeys = _OrderedKeys(keys);
  final List<Map<String, dynamic>> _rows;
  @override
  final ResourceRowKeys rowKeys;

  @override
  int get length => _rows.length;
  @override
  set length(int _) => throw UnsupportedError('Read-only rows');
  @override
  Map<String, dynamic> operator [](int index) => _rows[index];
  @override
  void operator []=(int index, Map<String, dynamic> value) =>
      throw UnsupportedError('Read-only rows');
}

class _OrderedKeys extends ResourceRowKeys {
  _OrderedKeys(this._keys);
  final List<String?> _keys;
  late final _unique = () {
    final index = <String, int>{}, repeated = <String>{};
    for (var i = 0; i < _keys.length; i++) {
      final key = _keys[i];
      if (key != null && index.putIfAbsent(key, () => i) != i) {
        repeated.add(key);
      }
    }
    return index..removeWhere((key, _) => repeated.contains(key));
  }();

  @override
  int? uniqueIndexOf(String key) => _unique[key];
  @override
  int get length => _keys.length;
  @override
  set length(int _) => throw UnsupportedError('Read-only keys');
  @override
  String? operator [](int index) => _keys[index];
  @override
  void operator []=(int index, String? value) =>
      throw UnsupportedError('Read-only keys');
}
