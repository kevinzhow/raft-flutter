bool lowerThreadSummaryUnread(
  Map<String, Map<String, dynamic>> summariesByChannel,
  String threadChannelId,
  int unreadCount,
) {
  var changed = false;
  for (final bucket in summariesByChannel.values) {
    for (final entry in bucket.entries.toList()) {
      final summary = entry.value;
      if (summary is! Map ||
          summary['threadChannelId'] != threadChannelId ||
          summary['unreadCount'] is! int ||
          (summary['unreadCount'] as int) <= unreadCount) {
        continue;
      }
      bucket[entry.key] = {
        ...Map<String, dynamic>.from(summary),
        'unreadCount': unreadCount,
        if (unreadCount == 0) 'firstUnreadMessageId': null,
      };
      changed = true;
    }
  }
  return changed;
}

void applyReadStateUnreadHint(
  Map<String, Map<String, dynamic>> summariesByChannel,
  Map fact,
) {
  final left = fact['unreadCount'], scope = fact['scopeId'];
  if (left is int && left >= 0 && scope is String) {
    lowerThreadSummaryUnread(summariesByChannel, scope, left);
  }
}
