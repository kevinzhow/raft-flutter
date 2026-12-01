enum MarkUnreadOutcome { counted, marked, nothing }

MarkUnreadOutcome resolveMarkUnreadOutcome(Object? answer) {
  final map = answer is Map ? answer : const {};
  switch (map['outcome']) {
    case 'counted':
      return MarkUnreadOutcome.counted;
    case 'marked':
      return MarkUnreadOutcome.marked;
    case 'nothing':
      return MarkUnreadOutcome.nothing;
  }
  final count = map['unreadCount'];
  if (count is num && count > 0) return MarkUnreadOutcome.counted;
  return map['markedUnread'] == true
      ? MarkUnreadOutcome.marked
      : MarkUnreadOutcome.nothing;
}
