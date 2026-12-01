import 'package:flutter/foundation.dart';

@immutable
class ParentThreadUnread {
  const ParentThreadUnread(this.count, this.hasMention);
  static const none = ParentThreadUnread(0, false);

  final int count;

  final bool hasMention;

  @override
  bool operator ==(Object other) =>
      other is ParentThreadUnread &&
      other.count == count &&
      other.hasMention == hasMention;

  @override
  int get hashCode => Object.hash(count, hasMention);
}

num _unread(Map<String, dynamic> row) {
  final value = row['unreadCount'];
  return value is num ? value : 0;
}

bool _counts(Map<String, dynamic> thread) =>
    _unread(thread) > 0 && thread['conversationKind'] != 'task';

Map<String, ParentThreadUnread> groupThreadUnreadByParent(
  Iterable<Map<String, dynamic>> threads,
) {
  final byParent = <String, ParentThreadUnread>{};
  for (final thread in threads) {
    final parent = thread['parentChannelId'];
    if (parent is! String || !_counts(thread)) continue;
    final current = byParent[parent];
    byParent[parent] = ParentThreadUnread(
      (current?.count ?? 0) + 1,
      current?.hasMention == true || thread['hasMention'] == true,
    );
  }
  return byParent;
}

double _positionTime(Map<String, dynamic> thread) {
  final time = DateTime.tryParse(
    '${thread['parentMessageCreatedAt'] ?? thread['lastReplyAt'] ?? ''}',
  );
  return time == null
      ? double.infinity
      : time.millisecondsSinceEpoch.toDouble();
}

List<Map<String, dynamic>> orderParentUnreadThreadsForJump(
  Iterable<Map<String, dynamic>> threads,
  String parentChannelId,
) {
  final matching = [
    for (final thread in threads)
      if (thread['parentChannelId'] == parentChannelId && _counts(thread))
        thread,
  ];
  final order = {for (var i = 0; i < matching.length; i++) matching[i]: i};
  matching.sort((a, b) {
    final c = _positionTime(a).compareTo(_positionTime(b));
    return c != 0 ? c : order[a]!.compareTo(order[b]!);
  });
  return matching;
}
