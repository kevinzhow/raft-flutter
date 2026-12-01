import '../data/activity_object_rows.dart';
import '../data/source_time_formatter.dart';
import 'activity_day_groups.dart';

class _RowTime {
  _RowTime(this.at, {required this.supported});
  final DateTime? at;
  final bool supported;
  String? day, stamp;
}

class ActivityShownRows {
  static final _times = Expando<_RowTime>();

  static _RowTime _of(Map<String, dynamic> row) => _times[row] ??= _RowTime(
    activityRowTime(row),
    supported: !isActivityObjectRow(row) || isArtifactActivityRow(row),
  );

  List<Map<String, dynamic>>? _base, _ordered;

  List<Map<String, dynamic>> order(List<Map<String, dynamic>> rows) {
    if (identical(rows, _base)) return _ordered!;
    bool supported(Map<String, dynamic> row) => _of(row).supported;
    final shown = rows.every(supported) ? rows : rows.where(supported).toList();
    DateTime? previous;
    var unreadable = false, sorted = true;
    for (final row in shown) {
      final at = _of(row).at;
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
    return _ordered = sorted ? shown : sortActivityRowsByTime(shown);
  }

  List<Map<String, dynamic>>? _groupRows;
  Object? _groupStamp;
  List<ActivityDayGroup>? _groups;

  List<ActivityDayGroup> groups(
    List<Map<String, dynamic>> rows, {
    required SourceTimeFormatter formatter,
    required DateTime now,
    required Object stamp,
  }) {
    final today = formatter.dayKey(now);
    final key = (stamp, today);
    if (identical(rows, _groupRows) && _groupStamp == key) return _groups!;
    final groups =
        <String, ({String label, List<Map<String, dynamic>> rows})>{};
    for (final row in rows) {
      final info = _of(row);
      final at = info.at;
      var raw = '';
      if (at != null) {
        if (info.stamp != '$stamp') {
          info.day = formatter.dayKey(at);
          info.stamp = '$stamp';
        }
        raw = info.day!;
      }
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
    _groupStamp = key as Object;
    return _groups = [
      for (final e in groups.entries)
        ActivityDayGroup(day: e.key, label: e.value.label, rows: e.value.rows),
    ];
  }
}
