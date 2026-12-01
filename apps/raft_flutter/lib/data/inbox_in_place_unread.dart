import 'package:raft_sync/raft_sync.dart'
    show canonicalUint64, canonicalWireSeq;

import 'inbox_counted_ids.dart';
import 'resource_row_reconcile.dart';

class LiveUnread {
  const LiveUnread({required this.counts, required this.mention, this.viewer});
  final bool counts, mention;

  final String? viewer;
}

const inboxReadInplaceFlagKey = 'inbox_read_inplace_v1';

const inPlaceUnreadKeys = [
  'unreadCount',
  'hasMention',
  'firstUnreadMessageId',
  'firstMentionMessageId',
];

int _count(Object? value) => value is num ? value.toInt() : 0;

Map<String, dynamic> inPlaceUnreadOf(Map row) => {
  for (final key in inPlaceUnreadKeys) key: row[key],
};

const _uncountedThreadSystemSubtypes = {
  'channel.self_unfollow_thread',
  'task.deleted_summary',
};

bool threadSystemMessageCounts(Map row, Map message, String? viewer) {
  if (row['conversationKind'] == 'task') return false;
  if (!message.containsKey('systemSubtype')) return false;
  final subtype = message['systemSubtype'];
  if (subtype is String && _uncountedThreadSystemSubtypes.contains(subtype)) {
    return false;
  }
  return !(message['causalActorType'] == 'user' &&
      viewer != null &&
      message['causalActorId'] == viewer);
}

Map<String, dynamic> liveUnreadFields(Map row, Map message, LiveUnread? live) {
  if (live == null || !live.counts) return const {};
  if (row['kind'] == 'thread' &&
      (row['isFollowing'] == false ||
          row['latestActivitySeq'] == null ||
          canonicalWireSeq(message['seq']) == null)) {
    return const {};
  }
  final counts =
      !(row['kind'] == 'thread' &&
          message['messageType'] == 'system' &&
          !threadSystemMessageCounts(row, message, live.viewer));
  final unread = _count(row['unreadCount']);
  return {
    if (counts) 'unreadCount': unread + 1,
    if (counts && unread == 0) 'firstUnreadMessageId': message['id'],
    if (live.mention) 'hasMention': true,
    if (live.mention && row['hasMention'] != true)
      'firstMentionMessageId': message['id'],
  };
}

Map<String, dynamic>? lateLiveUnreadFields(
  Map row,
  Map message,
  LiveUnread? live,
  InboxCountedIds counted, {
  BigInt? readSeq,
}) {
  final scope = activityScopeId(row), id = message['id'];
  final seq = canonicalWireSeq(message['seq']);
  if (live == null ||
      scope == null ||
      id is! String ||
      seq == null ||
      !counted.isLateUncounted(scope, id, seq)) {
    return null;
  }
  if (readSeq != null && seq <= readSeq) return null;
  final fields = liveUnreadFields(row, message, live);
  return fields.isEmpty ? null : fields;
}

bool readPersistedSkipsReread(
  Iterable<Map> items,
  String scopeId, {
  required bool listSettled,
  required bool flagOn,
}) {
  final row = items.where((r) => activityScopeId(r) == scopeId).firstOrNull;
  if (row == null) return false;
  return flagOn && listSettled && _count(row['unreadCount']) == 0;
}

Map<String, dynamic>? clearedByReadThrough(
  Map<String, dynamic> row, {
  required BigInt maxReadSeq,
  required bool markedUnread,
  int? unreadCount,
}) {
  if (markedUnread || (unreadCount ?? 0) > 0) return null;
  if (row['kind'] == 'mention_action') return null;
  final frontier = row['readState'];
  final latest = frontier is Map && frontier['latestActivity'] is Map
      ? canonicalUint64((frontier['latestActivity'] as Map)['seq'])
      : null;
  final display = canonicalUint64(row['latestActivitySeq']);
  if (latest == null || display == null) return null;
  if (latest > maxReadSeq || display > maxReadSeq) return null;
  if (_count(row['unreadCount']) == 0 &&
      row['hasMention'] != true &&
      row['firstUnreadMessageId'] == null &&
      row['firstMentionMessageId'] == null) {
    return null;
  }
  return {
    ...row,
    'unreadCount': 0,
    'hasMention': false,
    'firstUnreadMessageId': null,
    'firstMentionMessageId': null,
  };
}

typedef InPlaceApplied = ({List<Map<String, dynamic>> rows, int delta});

class InboxInPlaceUnread {
  static const hold = Duration(seconds: 90);

  final counted = InboxCountedIds();
  final _highWater = <String, ({BigInt seq, DateTime until, bool counts})>{};

  void reset() {
    counted.reset();
    _highWater.clear();
  }

  InPlaceApplied? apply(
    List<Map<String, dynamic>> rows,
    Map message,
    LiveUnread live, {
    required DateTime now,
    BigInt? readSeq,
    bool newestFirst = true,
  }) {
    final scope = message['channelId'], id = message['id'];
    final incoming = canonicalWireSeq(message['seq']);
    if (scope is! String || id is! String || incoming == null) return null;
    final at = rows.indexWhere(
      (row) => row['kind'] != 'mention_action' && activityScopeId(row) == scope,
    );
    if (at < 0) return null;
    final row = rows[at];
    final current = canonicalUint64(row['latestActivitySeq']);
    if (current == null) return null;
    if (incoming <= current) {
      final late = lateLiveUnreadFields(
        row,
        message,
        live,
        counted,
        readSeq: readSeq,
      );
      if (late == null) return null;
      final next = {...row, ...late};
      final local = _highWater[scope];
      if (local != null &&
          local.seq == current &&
          _count(next['unreadCount']) > _count(row['unreadCount'])) {
        _highWater[scope] = (seq: local.seq, until: local.until, counts: true);
      }
      return (
        rows: [...rows]..[at] = next,
        delta: _count(next['unreadCount']) - _count(row['unreadCount']),
      );
    }
    final advanced = advanceActivityRow(row, message);
    if (advanced == null) return null;
    final next = {...advanced, ...liveUnreadFields(row, message, live)};
    _highWater[scope] = (
      seq: incoming,
      until: now.add(hold),
      counts: live.counts || _highWater[scope]?.counts == true,
    );
    final moved = newestFirst
        ? [next, ...rows.take(at), ...rows.skip(at + 1)]
        : ([...rows]..[at] = next);
    return (
      rows: moved,
      delta: _count(next['unreadCount']) - _count(row['unreadCount']),
    );
  }

  bool noteApplied(Map message) {
    final scope = message['channelId'], id = message['id'];
    final seq = canonicalWireSeq(message['seq']);
    if (scope is! String || id is! String || seq == null) return true;
    return counted.noteCounted(scope, id, seq);
  }

  ({List<Map<String, dynamic>> rows, int delta}) keepAhead(
    List<Map<String, dynamic>> served,
    List<Map<String, dynamic>> current, {
    required DateTime now,
    bool newestFirst = true,
  }) {
    if (_highWater.isEmpty) return (rows: served, delta: 0);
    final shown = {for (final row in current) ?activityScopeId(row): row};
    var delta = 0;
    final kept = <Map<String, dynamic>>[];
    final rows = [
      for (final row in served)
        () {
          final scope = row['kind'] == 'mention_action'
              ? null
              : activityScopeId(row);
          final local = scope == null ? null : _highWater[scope];
          if (local == null) return row;
          final here = shown[scope];
          final seen = canonicalUint64(row['latestActivitySeq']);
          if (here == null ||
              canonicalUint64(here['latestActivitySeq']) != local.seq ||
              now.isAfter(local.until) ||
              seen == null ||
              seen >= local.seq) {
            _highWater.remove(scope);
            return row;
          }
          final next = {
            ...here,
            if (row.containsKey('readState')) 'readState': row['readState'],
            if (!local.counts) ...inPlaceUnreadOf(row),
          };
          delta += _count(next['unreadCount']) - _count(row['unreadCount']);
          kept.add(next);
          return next;
        }(),
    ];
    if (!newestFirst || kept.isEmpty) return (rows: rows, delta: delta);
    return (
      rows: [
        ...rows.where(kept.contains),
        ...rows.where((row) => !kept.contains(row)),
      ],
      delta: delta,
    );
  }
}
