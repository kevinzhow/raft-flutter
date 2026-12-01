import 'package:raft_sync/raft_sync.dart' show canonicalUint64;

import 'resource_row_reconcile.dart';

class InboxCountedIds {
  static const perRow = 64;
  static const total = 1024;

  final _rows = <String, _CountedRow>{};
  int _total = 0;

  void _forget(String scope) {
    final row = _rows.remove(scope);
    if (row != null) _total -= row.ids.length;
  }

  void noteServed(Iterable<Map> items, {required bool reset}) {
    final served = <String, BigInt?>{};
    for (final item in items) {
      if (activityScopeId(item) case final scope?) {
        served[scope] = canonicalUint64(item['latestActivitySeq']);
      }
    }
    if (reset) {
      for (final scope in _rows.keys.toList()) {
        if (!served.containsKey(scope)) _forget(scope);
      }
    }
    for (final MapEntry(key: scope, value: seq) in served.entries) {
      final row = _rows[scope] ??= _CountedRow();
      if (seq != null && (row.servedSeq == null || seq > row.servedSeq!)) {
        row.servedSeq = seq;
      }
      final covered = row.servedSeq;
      if (covered == null) continue;
      row.ids.removeWhere((_, idSeq) {
        final drop = idSeq <= covered;
        if (drop) _total -= 1;
        return drop;
      });
      if (row.blindTo != null && covered >= row.blindTo!) row.blindTo = null;
    }
  }

  bool isCounted(String scope, String messageId) =>
      _rows[scope]?.ids.containsKey(messageId) ?? false;

  bool isLateUncounted(String scope, String messageId, BigInt seq) {
    final row = _rows[scope];
    if (row == null ||
        row.servedSeq == null ||
        row.blindTo != null ||
        row.ids.containsKey(messageId)) {
      return false;
    }
    return seq > row.servedSeq!;
  }

  bool noteCounted(String scope, String messageId, BigInt seq) {
    final row = _rows[scope] ??= _CountedRow();
    if (row.ids.containsKey(messageId)) return true;
    if (row.ids.length >= perRow || _total >= total) {
      if (row.blindTo == null || seq > row.blindTo!) row.blindTo = seq;
      return false;
    }
    row.ids[messageId] = seq;
    _total += 1;
    return true;
  }

  void reset() {
    _rows.clear();
    _total = 0;
  }

  int sizeOf(String scope) => _rows[scope]?.ids.length ?? 0;
}

class _CountedRow {
  BigInt? servedSeq;
  final ids = <String, BigInt>{};

  BigInt? blindTo;
}
