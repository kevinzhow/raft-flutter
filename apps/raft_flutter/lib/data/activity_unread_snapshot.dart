import 'package:flutter/foundation.dart';

import 'resource_row_reconcile.dart';

class ActivityUnreadSnapshot {
  const ActivityUnreadSnapshot({
    required this.list,
    required this.visit,
    required this.rows,
    required this.kept,
    required this.read,
  });

  final String list;

  final int visit;

  final List<Map<String, dynamic>> rows;

  final List<String> kept;

  final Set<String> read;

  ActivityUnreadSnapshot copyWith({
    List<Map<String, dynamic>>? rows,
    List<String>? kept,
    Set<String>? read,
  }) => ActivityUnreadSnapshot(
    list: list,
    visit: visit,
    rows: rows ?? this.rows,
    kept: kept ?? this.kept,
    read: read ?? this.read,
  );

  static const maxKept = 500;

  static String? _key(Map row) => activityItemKey(row);

  static bool isRead(Map row) {
    if (row['kind'] == 'mention_action') return true;
    final quiet =
        ((row['unreadCount'] as num?) ?? 0) == 0 && row['hasMention'] != true;
    return row['kind'] == 'object'
        ? quiet
        : quiet && row['firstUnreadMessageId'] == null;
  }

  static Map<String, dynamic> asRead(Map<String, dynamic> row) => isRead(row)
      ? row
      : {
          ...row,
          'unreadCount': 0,
          'hasMention': false,
          'firstUnreadMessageId': null,
          'firstMentionMessageId': null,
          if (row['unreadParts'] != null) 'unreadParts': null,
        };

  static String activityOf(Map row) {
    if (row['kind'] == 'mention_action') return '${row['messageId']}';
    if (row['kind'] == 'object') return '${row['doneFrontierSeq']}';
    final latest = row['kind'] == 'thread'
        ? row['latestActivityMessageId']
        : row['lastMessageId'];
    return '$latest:${row['latestActivitySeq'] ?? ''}';
  }

  static ({List<Map<String, dynamic>> rows, List<String> kept}) show(
    List<Map<String, dynamic>> items,
    ActivityUnreadSnapshot? previous,
  ) {
    if (previous == null) return (rows: items, kept: const []);
    final listed = <String, Map<String, dynamic>>{
      for (final item in items) ?_key(item): item,
    };
    final leaving = <String>{};
    for (final row in previous.rows) {
      final key = _key(row);
      if (key != null &&
          !listed.containsKey(key) &&
          previous.read.contains(key)) {
        leaving.add(key);
      }
    }
    if (leaving.isEmpty) return (rows: items, kept: const []);
    final order = [
      for (final key in previous.kept)
        if (leaving.contains(key)) key,
    ];
    final known = order.toSet();
    for (final key in leaving) {
      if (known.add(key)) order.add(key);
    }
    final kept = order.length > maxKept
        ? order.sublist(order.length - maxKept)
        : order;
    final keeping = kept.toSet();

    final wasKept = previous.kept.toSet();
    bool stays(Map<String, dynamic> row, String key) {
      final now = listed[key];
      return now != null &&
          !wasKept.contains(key) &&
          activityOf(now) == activityOf(row);
    }

    final followers = <String, List<Map<String, dynamic>>>{};
    final leaders = <String, List<Map<String, dynamic>>>{};
    String? after;
    var leading = <Map<String, dynamic>>[];
    for (final row in previous.rows) {
      final key = _key(row);
      if (key == null) continue;
      if (stays(row, key)) {
        if (after == null && leading.isNotEmpty) {
          leaders[key] = leading;
          leading = [];
        }
        after = key;
        continue;
      }
      if (!keeping.contains(key)) continue;
      if (after == null) {
        leading.add(asRead(row));
      } else {
        (followers[after] ??= []).add(asRead(row));
      }
    }
    final rows = <Map<String, dynamic>>[];
    for (final item in items) {
      final key = _key(item);
      if (key != null) rows.addAll(leaders[key] ?? const []);
      rows.add(item);
      if (key != null) rows.addAll(followers[key] ?? const []);
    }
    rows.addAll(leading);
    return (rows: rows, kept: kept);
  }
}

class ActivityVisit {
  int _surfaces = 0;
  int _visit = 0;

  int get current => _visit;

  VoidCallback enter() {
    if (_surfaces == 0) _visit++;
    _surfaces++;
    var left = false;
    return () {
      if (left) return;
      left = true;
      _surfaces--;
    };
  }

  bool get active => _surfaces > 0;
}

class ActivityUnreadSnapshotStore {
  ActivityUnreadSnapshot? _snapshot;
  ActivityUnreadSnapshot? get current => _snapshot;

  static String listKey({
    required String? serverId,
    required String filter,
    String? scope,
    String sort = 'desc',
  }) => '$serverId|$filter|${scope ?? ''}|$sort';

  List<Map<String, dynamic>> shown(
    List<Map<String, dynamic>> items, {
    required String? list,
    required int visit,
  }) {
    if (list == null) {
      _snapshot = null;
      return items;
    }
    final previous =
        _snapshot != null &&
            _snapshot!.list == list &&
            _snapshot!.visit == visit
        ? _snapshot
        : null;
    final shown = ActivityUnreadSnapshot.show(items, previous);
    _record(list, visit, shown.rows, shown.kept, previous);
    return shown.rows;
  }

  void _record(
    String list,
    int visit,
    List<Map<String, dynamic>> rows,
    List<String> kept,
    ActivityUnreadSnapshot? current,
  ) {
    if (current != null &&
        _sameRows(current.rows, rows) &&
        listEquals(current.kept, kept)) {
      return;
    }
    _snapshot = ActivityUnreadSnapshot(
      list: list,
      visit: visit,
      rows: rows,
      kept: kept,
      read: current?.read ?? const {},
    );
  }

  static bool _sameRows(List a, List b) =>
      a.length == b.length &&
      Iterable<int>.generate(a.length).every((i) => identical(a[i], b[i]));

  void drop() => _snapshot = null;

  void noteRead(Iterable<String> keys) {
    final snapshot = _snapshot;
    if (snapshot == null) return;
    Set<String>? read;
    for (final key in keys) {
      if (snapshot.read.contains(key) || (read?.contains(key) ?? false)) {
        continue;
      }
      read ??= {...snapshot.read};
      read.add(key);
    }
    if (read != null) _snapshot = snapshot.copyWith(read: read);
  }

  void forgetUnreadAgain(Iterable<Map<String, dynamic>> items) {
    final snapshot = _snapshot;
    if (snapshot == null || snapshot.read.isEmpty) return;
    final again = [
      for (final item in items)
        if (((item['unreadCount'] as num?) ?? 0) > 0)
          if (activityItemKey(item) case final key?
              when snapshot.read.contains(key))
            key,
    ];
    if (again.isEmpty) return;
    _snapshot = snapshot.copyWith(
      read: snapshot.read.difference(again.toSet()),
    );
  }

  Map<String, dynamic>? keptRow(String key) {
    final snapshot = _snapshot;
    if (snapshot == null || !snapshot.kept.contains(key)) return null;
    return snapshot.rows
        .where((row) => activityItemKey(row) == key)
        .firstOrNull;
  }

  int indexOf(String key, List<Map<String, dynamic>> items) {
    final rows = _snapshot?.rows ?? const <Map<String, dynamic>>[];
    final at = rows.indexWhere((row) => activityItemKey(row) == key);
    if (at == -1) return items.length;
    int indexIn(Map<String, dynamic> row) => items.indexWhere(
      (item) => activityItemKey(item) == activityItemKey(row),
    );
    for (final row in rows.skip(at + 1)) {
      final index = indexIn(row);
      if (index != -1) return index;
    }
    for (final row in rows.take(at).toList().reversed) {
      final index = indexIn(row);
      if (index != -1) return index + 1;
    }
    return items.length;
  }

  void dropWhere(bool Function(Map<String, dynamic> row) matches) {
    final snapshot = _snapshot;
    if (snapshot == null || !snapshot.rows.any(matches)) return;
    final rows = [
      for (final row in snapshot.rows)
        if (!matches(row)) row,
    ];
    final left = {for (final row in rows) activityItemKey(row)};
    _snapshot = snapshot.copyWith(
      rows: rows,
      kept: [
        for (final key in snapshot.kept)
          if (left.contains(key)) key,
      ],
    );
  }

  VoidCallback? take(String key) {
    final taken = _snapshot;
    if (taken == null) return null;
    final index = taken.rows.indexWhere((row) => activityItemKey(row) == key);
    if (index == -1 || !taken.kept.contains(key)) return null;
    final item = taken.rows[index];
    final above = [
      for (final row in taken.rows.take(index)) activityItemKey(row),
    ].reversed.toList();
    dropWhere((row) => activityItemKey(row) == key);
    return () {
      final now = _snapshot;
      if (now == null || now.list != taken.list || now.visit != taken.visit) {
        return;
      }
      if (now.rows.any((row) => activityItemKey(row) == key)) return;
      final keys = [for (final row in now.rows) activityItemKey(row)];
      final anchor = above.where(keys.contains).firstOrNull;
      final at = anchor == null ? 0 : keys.indexOf(anchor) + 1;
      _snapshot = now.copyWith(
        rows: [...now.rows.take(at), item, ...now.rows.skip(at)],
        kept: [...now.kept, key],
        read: {...now.read, key},
      );
    };
  }

  void patch(Map<String, dynamic> Function(Map<String, dynamic> row) apply) {
    final snapshot = _snapshot;
    if (snapshot == null) return;
    final rows = [for (final row in snapshot.rows) apply(row)];
    if (!_sameRows(rows, snapshot.rows)) {
      _snapshot = snapshot.copyWith(rows: rows);
    }
  }
}
