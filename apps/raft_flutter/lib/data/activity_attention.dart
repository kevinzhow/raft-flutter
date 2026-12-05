import 'resource_row_reconcile.dart' show activityScopeId;

/// The unread count the accepted Activity window gives the conversation
/// [scopeId] (a thread's own channel for a thread); null when it lists none.
int? activityRowUnread(Iterable<Map> rows, String scopeId) {
  for (final row in rows) {
    if (activityScopeId(row) != scopeId) continue;
    if (row['doneAt'] != null) return 0;
    final count = row['unreadCount'];
    return count is num && count.isFinite && count > 0 ? count.toInt() : 0;
  }
  return null;
}

/// Accept only the Activity field of a complete summary response. Broader
/// channel unread counts never stand in for an unknown Activity count.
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

/// The app icon badge (Web `notifications/badge.ts`): each member server's
/// `/servers/unread-summary` Activity count, its unread conversation messages
/// plus its separately reported unread objects. No live message adds to it;
/// the in-app Activity count keeps its own live window. The server's mobile
/// push badge still counts only conversation messages
/// (pushService.loadMobilePushBadge).
///
/// null when a counted member's summary is unknown: an OS badge must not turn
/// an unavailable count into a smaller total.
///
/// Servers whose notification level is `none` ([silencedServerIds]) do not
/// count (Web v1.24 `notificationBadgeCount`: "Activity unread summed over
/// every server whose level is not none"); their unknown count never blocks
/// the total either.
int? knownActivityBadgeTotal({
  required Iterable<String> memberServerIds,
  required Map<String, int?> summary,
  Set<String> silencedServerIds = const {},
}) {
  var total = 0;
  for (final id in memberServerIds.toSet().difference(silencedServerIds)) {
    final count = summary[id];
    if (count == null) return null;
    total += count;
  }
  return total;
}
