// Source: packages/shared/src/activityObjectsContract.ts and
// packages/web/src/store/{inboxStore,objectActivityRow}.ts at v1.24.0.
// `kind: "object"` rows ride in `/channels/inbox` items beside conversations.

import 'package:raft_client/raft_client.dart' show RaftEvent;
import 'package:raft_sync/raft_sync.dart' show ActivityChangedEvent;

/// Whether [row] is an object Activity row.
bool isActivityObjectRow(Map row) => row['kind'] == 'object';

bool isArtifactActivityRow(Map row) =>
    isActivityObjectRow(row) && row['objectKind'] == 'artifact';

String? activityObjectHomeChannelId(Map row) => switch (row['home']) {
  {'kind': 'channel', 'channelId': final String id} => id,
  _ => null,
};

String? objectActivityChangedServer(RaftEvent event) {
  if (event.name != ActivityChangedEvent.name) return null;
  return switch (ActivityChangedEvent.read(event.payload)) {
    ActivityChangedEvent(source: 'object', :final serverId)
        when serverId.isNotEmpty =>
      serverId,
    _ => null,
  };
}

/// Row key `object:<objectKind>:<objectId>` (Web `getInboxItemKey`).
String? activityObjectKey(Map row) {
  final kind = row['objectKind'], id = row['objectId'];
  return kind is String && kind.isNotEmpty && id is String && id.isNotEmpty
      ? 'object:$kind:$id'
      : null;
}

/// An object row shows read: no unread parts and no mention.
bool activityObjectRowIsRead(Map row) =>
    ((row['unreadCount'] as num?) ?? 0) == 0 && row['hasMention'] != true;

int _count(Object? value) => value is num && value >= 0 ? value.toInt() : 0;

/// Only positive unread counts contribute to the object totals.
bool activityObjectHasUnread(Map row) => _count(row['unreadCount']) > 0;

bool isUnreadActivityFilter(String filter) =>
    filter == 'unread' || filter == 'unread_mentions';

/// The object counts of an inbox answer. They are never part of `totalCount`,
/// `totalUnreadCount` or `activeUnreadCount`; an answer without them (the
/// Artifacts flag off, a scoped empty) reads as 0, as Web does.
class ActivityObjectCounts {
  const ActivityObjectCounts({
    this.objectCount = 0,
    this.objectUnreadCount = 0,
    this.objectMentionUnreadCount = 0,
  });

  /// Object rows matching this request's filter.
  final int objectCount;

  /// Unread object rows over every page, any filter.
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

  /// Web v1.45 `countsInObjectMentionUnread` for a listed row. Mentions
  /// includes new comments since a read mention. Done also removes the row,
  /// but a previous read has already accounted for its unread counts.
  ActivityObjectCounts afterRead(Map row, String filter, {bool done = false}) {
    final unread = activityObjectHasUnread(row);
    // A read leaves an Unread list immediately. Its retained copy is
    // display-only, so a later Done cannot subtract it again.
    final leaves = isUnreadActivityFilter(filter) ? unread : done;
    final mentioned =
        row['hasMention'] == true ||
        filter == 'mentions' ||
        filter == 'unread_mentions';
    return ActivityObjectCounts(
      objectCount: leaves && objectCount > 0 ? objectCount - 1 : objectCount,
      objectUnreadCount: unread && objectUnreadCount > 0
          ? objectUnreadCount - 1
          : objectUnreadCount,
      objectMentionUnreadCount:
          unread && mentioned && objectMentionUnreadCount > 0
          ? objectMentionUnreadCount - 1
          : objectMentionUnreadCount,
    );
  }

  /// Web `objectUnreadCountForFilter` excludes global object unread counts
  /// from named conversation scopes.
  int unreadForFilter(String filter, {String? scope}) {
    if (scope != null && scope != 'artifacts') return 0;
    return switch (filter) {
      'mentions' => objectMentionUnreadCount,
      'unread_mentions' => objectCount,
      _ => objectUnreadCount,
    };
  }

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
