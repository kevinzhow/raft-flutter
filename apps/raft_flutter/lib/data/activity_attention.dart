import 'resource_row_reconcile.dart' show activityScopeId;

int activityBadgeTotal({
  required String? currentServerId,
  required int? currentTotal,
  required Iterable<String> memberServerIds,
  required int? Function(String serverId) summaryCount,
}) {
  var total = 0;
  for (final id in {...memberServerIds, ?currentServerId}) {
    total += id == currentServerId && currentTotal != null
        ? currentTotal
        : (summaryCount(id) ?? 0);
  }
  return total;
}

int? activityRowUnread(Iterable<Map> rows, String scopeId) {
  for (final row in rows) {
    if (activityScopeId(row) != scopeId) continue;
    if (row['doneAt'] != null) return 0;
    final count = row['unreadCount'];
    return count is num && count.isFinite && count > 0 ? count.toInt() : 0;
  }
  return null;
}

Map<String, int?>? activitySummaryCounts(dynamic value) {
  if (value is! List) return null;
  return {
    for (final row in value.whereType<Map>())
      if (row['serverId'] is String && (row['serverId'] as String).isNotEmpty)
        row['serverId'] as String: activitySummaryCount(row),
  };
}

int? activitySummaryCount(Map row) {
  final conversations = _summaryCount(row['activityUnreadCount']);
  if (conversations == null) return null;
  return conversations + (_summaryCount(row['activityObjectUnreadCount']) ?? 0);
}

int? _summaryCount(Object? value) => switch (value) {
  num count
      when count.isFinite &&
          count >= 0 &&
          count % 1 == 0 &&
          count <= 9007199254740991 =>
    count.toInt(),
  _ => null,
};

/// Servers whose notification level is `none` ([silencedServerIds]) do not
int? knownActivityBadgeTotal({
  required String? currentServerId,
  required int? currentTotal,
  required Iterable<String> memberServerIds,
  required Map<String, int?> summary,
  Set<String> silencedServerIds = const {},
}) {
  final members = memberServerIds.toSet().difference(silencedServerIds);
  if (members.any(
    (id) =>
        (id == currentServerId ? currentTotal ?? summary[id] : summary[id]) ==
        null,
  )) {
    return null;
  }
  return activityBadgeTotal(
    currentServerId: members.contains(currentServerId) ? currentServerId : null,
    currentTotal: currentTotal,
    memberServerIds: members,
    summaryCount: (id) => summary[id],
  );
}
