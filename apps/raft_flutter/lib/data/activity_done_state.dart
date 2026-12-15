import 'package:raft_sync/raft_sync.dart' show canonicalUint64, maxSafeInteger;

import 'activity_object_rows.dart';

/// Marker-bound pending Done bridge from Source inboxStore. Its lifetime ends
/// after the owned reconciliation; it is never persisted as a completed fact.
class ActivityDoneState {
  final _requests = <String, int>{};
  final _markers = <String, _DoneHold>{};
  int _sequence = 0;
  DateTime? _until;

  static String? key(Map row) {
    final kind = row['kind'];
    if (kind == 'mention_action') return null;
    final id = kind == 'thread' ? row['threadChannelId'] : row['channelId'];
    return id is String && id.isNotEmpty ? '$kind:$id' : null;
  }

  /// Normalize row evidence from the authority union, using the shared uint64
  /// parser and the ledger's safe-number boundary. Display/storage frontiers
  /// cannot substitute for absent, corrupt or incomplete read-state evidence.
  static String? marker(Map row) {
    final frontier = row['readState'];
    if (frontier is! Map || frontier['kind'] != 'present') return null;
    final read = canonicalUint64(frontier['maxReadSeq']);
    final version = frontier['readStateVersion'];
    final latest = frontier['latestActivity'];
    if (read == null ||
        read > BigInt.from(maxSafeInteger) ||
        version is! int ||
        version < 0 ||
        version > maxSafeInteger ||
        latest is! Map ||
        latest['messageId'] is! String ||
        (latest['messageId'] as String).isEmpty ||
        canonicalUint64(latest['seq']) == null) {
      return null;
    }
    return latest['seq'] as String;
  }

  static bool isJoint(Map row) =>
      row[row['kind'] == 'thread' ? 'parentChannelType' : 'channelType'] ==
      'joint';

  static BigInt? caughtUpFrontier(
    Map row, {
    required BigInt shown,
    required BigInt previous,
  }) {
    final frontier = canonicalUint64(row['doneFrontierSeq']);
    final latest = canonicalUint64(row['latestActivitySeq']);
    return !isJoint(row) &&
            frontier != null &&
            frontier > previous &&
            frontier <= shown &&
            latest != null &&
            latest <= shown
        ? frontier
        : null;
  }

  int begin(Map row, DateTime now) {
    final id = key(row)!;
    final ticket = _requests[id] = ++_sequence;
    final latest = marker(row);
    _markers.remove(id);
    if (latest != null) {
      final initialFrontier = canonicalUint64(row['doneFrontierSeq']);
      _markers[id] = _DoneHold(
        BigInt.parse(latest),
        isJoint(row) ||
                initialFrontier == null ||
                initialFrontier == BigInt.zero
            ? null
            : canonicalUint64(row['latestActivitySeq']),
        initialFrontier,
      );
      final expiry = now.add(const Duration(seconds: 30));
      if (_until == null || expiry.isAfter(_until!)) _until = expiry;
    }
    return ticket;
  }

  bool accepts(String key, int ticket) => _requests[key] == ticket;

  /// The first Done acknowledged what the old storage frontier covered. If
  /// its re-read only catches the frontier up to activity already on screen,
  /// repeat the same action once with that accepted frontier.
  Future<void> reconcile(
    String key,
    int ticket, {
    required bool Function() current,
    required Future<void> Function() refresh,
    required Future<void> Function(String frontier) repeat,
  }) async {
    if (!accepts(key, ticket)) return;
    final hold = _markers[key];
    await refresh();
    final frontier = hold?.repeatThrough;
    if (!current() ||
        !accepts(key, ticket) ||
        !identical(_markers[key], hold) ||
        frontier == null) {
      return;
    }
    hold!.catchingUp = false;
    await repeat(frontier.toString());
    if (current() && accepts(key, ticket)) await refresh();
  }

  void disarm(String key, int ticket) {
    if (accepts(key, ticket)) _markers.remove(key);
  }

  void finish(String key, int ticket) {
    if (!accepts(key, ticket)) return;
    _markers.remove(key);
    _requests.remove(key);
  }

  void clear() {
    _requests.clear();
    _markers.clear();
    _until = null;
  }

  static List<Map<String, dynamic>> groups(
    List<Map<String, dynamic>> groups,
    List<Map<String, dynamic>> removed,
    String? selected,
  ) => groups.expand((group) {
    final count = removed
        .where(
          (row) =>
              (const {'thread', 'task'}.contains(row['kind'])
                  ? row['parentChannelId']
                  : row['channelId']) ==
              group['channelId'],
        )
        .length;
    if (count == 0) return [group];
    final next = ((group['count'] as num? ?? 0).toInt() - count).clamp(
      0,
      1 << 53,
    );
    return next > 0 || group['channelId'] == selected
        ? [
            {...group, 'count': next},
          ]
        : <Map<String, dynamic>>[];
  }).toList();

  Map<String, dynamic> window(
    Map value,
    DateTime now, {
    String? selectedChannelId,
  }) {
    if (_until != null && now.isAfter(_until!)) {
      _markers.clear();
      _until = null;
    }
    return withoutRows(value, (row) {
      final id = key(row);
      if (id == null) return false;
      final hold = _markers[id];
      if (hold != null && hold.covers(row, marker(row))) return true;
      _markers.remove(id);
      return false;
    }, selectedChannelId: selectedChannelId);
  }

  static Map<String, dynamic> withoutRows(
    Map value,
    bool Function(Map<String, dynamic>) removedRow, {
    String? selectedChannelId,
    String filter = 'all',
    Map<String, dynamic>? tail,
  }) {
    final kept = <Map<String, dynamic>>[], removed = <Map<String, dynamic>>[];
    final originalObjects = ActivityObjectCounts.fromWindow(value);
    var objects = originalObjects;
    void remove(Map<String, dynamic> row) {
      if (isActivityObjectRow(row)) {
        objects = objects.afterRead(row, filter, done: true);
      } else {
        removed.add(row);
      }
    }

    // A row loaded on a later page still contributes to the first page totals.
    if (tail != null) remove(tail);
    for (final entry
        in (value['items'] as List? ?? const []).whereType<Map>()) {
      final row = Map<String, dynamic>.from(entry);
      if (removedRow(row)) {
        remove(row);
      } else {
        kept.add(row);
      }
    }
    final unread = removed.fold<int>(
      0,
      (sum, row) => sum + (row['unreadCount'] as num? ?? 0).toInt(),
    );
    return {
      ...Map<String, dynamic>.from(value),
      'items': kept,
      if (objects != originalObjects) ...{
        'objectCount': objects.objectCount,
        'objectUnreadCount': objects.objectUnreadCount,
        'objectMentionUnreadCount': objects.objectMentionUnreadCount,
      },
      for (final field in [
        'totalCount',
        'total',
        'allCount',
        'unfilteredCount',
      ])
        if (value[field] is num)
          field: ((value[field] as num).toInt() - removed.length).clamp(
            0,
            1 << 53,
          ),
      for (final field in ['totalUnreadCount', 'activeUnreadCount'])
        if (value[field] is num)
          field: ((value[field] as num).toInt() - unread).clamp(0, 1 << 53),
      if (value['groups'] is List)
        'groups': groups(
          (value['groups'] as List)
              .whereType<Map>()
              .map(Map<String, dynamic>.from)
              .toList(),
          removed,
          selectedChannelId,
        ),
    };
  }

  static Map<String, dynamic> withRestoredRowCounts(
    Map<String, dynamic> window,
    Map<String, dynamic> row,
  ) {
    final unread = (row['unreadCount'] as num).toInt();
    final thread = row['kind'] == 'thread';
    final groupId = row[thread ? 'parentChannelId' : 'channelId'];
    final groupAt = row[thread ? 'lastActivityAt' : 'lastMessageAt'];
    final groups = switch (window['groups']) {
      final List entries => entries.whereType<Map>().toList(),
      _ => null,
    };
    if (groups != null && groupId is String && groupAt is String) {
      final existing = groups.indexWhere((g) => g['channelId'] == groupId);
      if (existing < 0) {
        groups.add({
          'channelId': groupId,
          'channelName': row[thread ? 'parentChannelName' : 'channelName'],
          'channelType': row[thread ? 'parentChannelType' : 'channelType'],
          'lastActivityAt': groupAt,
          'count': 1,
        });
      } else {
        final group = groups[existing];
        groups[existing] = {
          ...group,
          'count': ((group['count'] as num?)?.toInt() ?? 0) + 1,
          if (_groupTime(row) > _groupTime(group)) 'lastActivityAt': groupAt,
        };
      }
      groups.sort(_compareGroups);
    }
    return {
      ...window,
      for (final field in [
        'totalCount',
        'total',
        'allCount',
        'unfilteredCount',
      ])
        if (window[field] case final num count) field: count.toInt() + 1,
      if (window['activeUnreadCount'] case final num count)
        'activeUnreadCount': count.toInt() + unread,
      'groups': ?groups,
    };
  }

  static num _groupTime(Map group) =>
      DateTime.tryParse(
        '${group['lastActivityAt'] ?? group['lastMessageAt'] ?? ''}',
      )?.millisecondsSinceEpoch ??
      double.negativeInfinity;

  static int _compareGroups(Map left, Map right) {
    final leftDm = left['channelType'] == 'dm';
    final rightDm = right['channelType'] == 'dm';
    if (leftDm != rightDm) return leftDm ? -1 : 1;
    final time = _groupTime(right).compareTo(_groupTime(left));
    if (time != 0) return time;
    final name = '${left['channelName']}'.compareTo('${right['channelName']}');
    return name != 0
        ? name
        : '${left['channelId']}'.compareTo('${right['channelId']}');
  }
}

/// Web inboxDoneEvent.ts: object and conversation positions are distinct.
class RemoteActivityDone {
  const RemoteActivityDone._(this.id, this.key, this.done, this.position);

  static const name = 'activity_done:updated';
  final String id;
  final String key;
  final bool done;
  final BigInt? position;

  static RemoteActivityDone? read(Object? value, String? serverId) {
    if (value is! Map ||
        serverId == null ||
        serverId.isEmpty ||
        value['serverId'] != serverId ||
        !value.containsKey('position')) {
      return null;
    }
    final id = value['rowId'];
    final object = value['rowKind'] == 'object';
    final key = object
        ? activityObjectKey({'objectKind': value['objectKind'], 'objectId': id})
        : _conversationKey(value['rowKind'], id);
    final done = value['done'];
    final raw = value['position'];
    final position = canonicalUint64(raw);
    if (key == null ||
        done is! bool ||
        raw != null && (position == null || position == BigInt.zero || !done)) {
      return null;
    }
    return RemoteActivityDone._(id as String, key, done, position);
  }

  static String? _conversationKey(Object? kind, Object? id) {
    if (id is! String || id.isEmpty) return null;
    return switch (kind) {
      'channel' || 'dm' => 'channel:$id',
      'thread' || 'task' => 'thread:$id',
      _ => null,
    };
  }

  static bool _thread(Map row) =>
      row['kind'] == 'thread' || row['kind'] == 'task';

  bool get isObject => key.startsWith('object:');

  static BigInt? frontier(Map row) => canonicalUint64(
    row[isActivityObjectRow(row) ? 'doneFrontierSeq' : 'latestActivitySeq'],
  );

  static String? keyOf(Map row) => isActivityObjectRow(row)
      ? activityObjectKey(row)
      : _conversationKey(
          row['kind'],
          row[_thread(row) ? 'threadChannelId' : 'channelId'],
        );

  // Joint display and storage positions are different sequence domains.
  static bool _joint(Map row) =>
      row[_thread(row) ? 'parentChannelType' : 'channelType'] == 'joint';

  bool covers(Map row) {
    if (keyOf(row) != key || _joint(row)) return false;
    final limit = position;
    final latest = frontier(row);
    return limit == null || latest != null && latest <= limit;
  }
}

/// Remote holds belong to the session's accepted window. They cannot disarm
/// an in-flight Done that the mounted page itself owns.
class RemoteActivityDoneHolds {
  final _held = <String, ({BigInt through, DateTime until})>{};

  void clear() => _held.clear();

  BigInt? release(RemoteActivityDone event, DateTime now) {
    final hold = _held.remove(event.key);
    return hold != null && !now.isAfter(hold.until) ? hold.through : null;
  }

  bool holdsReread(String id, BigInt? seq, DateTime now) {
    final hold = _held['channel:$id'] ?? _held['thread:$id'];
    return hold != null &&
        !now.isAfter(hold.until) &&
        (seq == null || seq <= hold.through);
  }

  void remember(RemoteActivityDone event, Map row, DateTime now) {
    // Null covers the listed row. Remember only its observed position so a
    // subsequent new message can reopen it.
    final through =
        (event.isObject ? null : event.position) ??
        RemoteActivityDone.frontier(row);
    if (through == null) return;
    _remember(event.key, through, now);
  }

  /// A second Done can arrive after the first one removed this row and Undo
  /// released its hold. Keep the new bound only for a row we already knew.
  void rememberAbsent(
    RemoteActivityDone event,
    DateTime now, {
    BigInt? releasedThrough,
    bool restoring = false,
  }) {
    final active = _held[event.key];
    final prior = active != null && !now.isAfter(active.until)
        ? active.through
        : null;
    final known =
        prior ?? releasedThrough ?? (restoring ? event.position : null);
    if (known == null) return;
    final next = event.position ?? known;
    _remember(event.key, prior != null && prior > next ? prior : next, now);
  }

  void _remember(String key, BigInt through, DateTime now) {
    _held[key] = (
      through: through,
      until: now.add(const Duration(seconds: 90)),
    );
  }

  bool covers(Map row, DateTime now) {
    final hold = _held[RemoteActivityDone.keyOf(row)];
    final latest = RemoteActivityDone.frontier(row);
    return hold != null &&
        !now.isAfter(hold.until) &&
        !RemoteActivityDone._joint(row) &&
        latest != null &&
        latest <= hold.through;
  }

  List<Map<String, dynamic>> withoutCoveredRows(
    List<Map<String, dynamic>> rows,
    DateTime now,
  ) => _held.isEmpty ? rows : rows.where((r) => !covers(r, now)).toList();

  Map window(
    Map value,
    DateTime now, {
    String? selectedChannelId,
    String filter = 'all',
  }) {
    _held.removeWhere((_, hold) => now.isAfter(hold.until));
    if (_held.isEmpty) return value;
    return ActivityDoneState.withoutRows(
      value,
      (row) {
        final key = RemoteActivityDone.keyOf(row);
        final hold = _held[key];
        if (hold == null || RemoteActivityDone._joint(row)) return false;
        final latest = RemoteActivityDone.frontier(row);
        if (latest == null) return false;
        if (latest <= hold.through) return true;
        _held.remove(key);
        return false;
      },
      selectedChannelId: selectedChannelId,
      filter: filter,
    );
  }
}

class _DoneHold {
  _DoneHold(this.marker, this.displayed, this.initialFrontier);

  BigInt marker;
  final BigInt? displayed, initialFrontier;
  bool catchingUp = true;
  BigInt? repeatThrough;

  bool covers(Map row, String? rawMarker) {
    final next = canonicalUint64(rawMarker);
    if (next == null) return false;
    // Main and facets reads can finish in either order.
    if (next <= marker) return true;
    final shown = displayed;
    final startedAt = initialFrontier;
    if (!catchingUp || shown == null || startedAt == null || next > shown) {
      return false;
    }
    final frontier = ActivityDoneState.caughtUpFrontier(
      row,
      shown: shown,
      previous: startedAt,
    );
    if (frontier == null) return false;
    marker = next;
    if (repeatThrough == null || frontier > repeatThrough!) {
      repeatThrough = frontier;
    }
    return true;
  }
}
