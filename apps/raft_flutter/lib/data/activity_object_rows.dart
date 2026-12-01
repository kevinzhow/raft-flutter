import 'package:raft_client/raft_client.dart' show RaftEvent;
import 'package:raft_sync/raft_sync.dart' show ActivityChangedEvent;

bool isActivityObjectRow(Map row) => row['kind'] == 'object';

bool isArtifactActivityRow(Map row) =>
    isActivityObjectRow(row) && row['objectKind'] == 'artifact';

String? objectActivityChangedServer(RaftEvent event) {
  if (event.name != ActivityChangedEvent.name) return null;
  return switch (ActivityChangedEvent.read(event.payload)) {
    ActivityChangedEvent(source: 'object', :final serverId)
        when serverId.isNotEmpty =>
      serverId,
    _ => null,
  };
}

String? activityObjectKey(Map row) {
  final kind = row['objectKind'], id = row['objectId'];
  return kind is String && kind.isNotEmpty && id is String && id.isNotEmpty
      ? 'object:$kind:$id'
      : null;
}

bool activityObjectRowIsRead(Map row) =>
    ((row['unreadCount'] as num?) ?? 0) == 0 && row['hasMention'] != true;

int _count(Object? value) => value is num && value >= 0 ? value.toInt() : 0;

class ActivityObjectCounts {
  const ActivityObjectCounts({
    this.objectCount = 0,
    this.objectUnreadCount = 0,
    this.objectMentionUnreadCount = 0,
  });

  final int objectCount;

  final int objectUnreadCount;
  final int objectMentionUnreadCount;

  static const none = ActivityObjectCounts();

  factory ActivityObjectCounts.fromWindow(Object? window) {
    if (window is! Map) return none;
    return ActivityObjectCounts(
      objectCount: _count(window['objectCount']),
      objectUnreadCount: _count(window['objectUnreadCount']),
      objectMentionUnreadCount: _count(window['objectMentionUnreadCount']),
    );
  }

  int unreadForFilter(String filter) => switch (filter) {
    'mentions' => objectMentionUnreadCount,
    'unread_mentions' => objectCount,
    _ => objectUnreadCount,
  };

  @override
  bool operator ==(Object other) =>
      other is ActivityObjectCounts &&
      other.objectCount == objectCount &&
      other.objectUnreadCount == objectUnreadCount &&
      other.objectMentionUnreadCount == objectMentionUnreadCount;
  @override
  int get hashCode =>
      Object.hash(objectCount, objectUnreadCount, objectMentionUnreadCount);
}
