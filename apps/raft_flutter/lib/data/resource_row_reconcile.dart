import 'dart:collection';

import 'package:raft_client/raft_client.dart'
    show RaftClient, RaftEvent, readHiddenForMe;
import 'package:raft_sync/raft_sync.dart'
    show canonicalUint64, canonicalWireSeq, ReadStateLedger;

import 'activity_done_state.dart';
import 'activity_object_rows.dart';

/// A live message event that takes its row out of a server-backed list: a
/// deletion, or a delete for me. A Saved read filters every personal hide
/// (savedService.ts `visibleAfterPersonalHides`) and keeps none of the
/// timeline's thread-root placeholder, so both kinds of hide drop the row.
bool dropsSavedRow(RaftEvent event) =>
    event.name == 'message:deleted' ||
    (event.name == 'message:hidden' && readHiddenForMe(event.payload) != null);

/// Source inboxStore getInboxItemKey: one row per conversation scope.
String? activityItemKey(Map row) {
  final kind = row['kind'];
  if (kind == 'mention_action') {
    final id = row['id'];
    return id is String && id.isNotEmpty ? 'mention_action:$id' : null;
  }
  // An object row is keyed by its object, not a conversation.
  if (kind == 'object') return activityObjectKey(row);
  final id = kind == 'thread' ? row['threadChannelId'] : row['channelId'];
  return kind is String && id is String && id.isNotEmpty ? '$kind:$id' : null;
}

/// The read/unread scope of an Activity row (thread rows read their thread).
String? activityScopeId(Map row) {
  final kind = row['kind'];
  if (kind == 'mention_action' || kind == 'object') return null;
  final id = kind == 'thread' ? row['threadChannelId'] : row['channelId'];
  return id is String && id.isNotEmpty ? id : null;
}

/// An optimistic read at the activity frontier the user saw when opening.
/// Web's inboxOpenReadHolds keeps it for an outstanding pre-open answer.
class ActivityReadHold {
  ActivityReadHold({
    required this.frontier,
    required this.at,
    required this.versionAtRead,
    required this.inboxLoad,
  });

  final BigInt frontier;
  final DateTime at;
  final int? versionAtRead;
  final int? inboxLoad;

  bool expired(DateTime now, int? request) {
    final duration = inboxLoad != null && inboxLoad == request
        ? const Duration(seconds: 90)
        : const Duration(seconds: 3);
    return now.difference(at) > duration;
  }

  BigInt? frontierFor(DateTime now, int? request) =>
      expired(now, request) ? null : frontier;
}

/// Read projections already retained by an Activity window. An older cached
/// window cannot replace a newer accepted cursor version for the same scope.
Map<String, Map<String, dynamic>> activityRowsByReadVersion(
  Iterable<Map<String, dynamic>> rows,
) {
  final result = <String, Map<String, dynamic>>{};
  int version(Map? row) {
    final state = row?['readState'];
    return state is Map && state['readStateVersion'] is int
        ? state['readStateVersion'] as int
        : 0;
  }

  for (final row in rows) {
    final id = activityScopeId(row);
    if (id != null && version(row) >= version(result[id])) result[id] = row;
  }
  return result;
}

/// Every channel identity a row discloses (thread, parent and own channel).
Iterable<String> rowChannelIds(Map row) sync* {
  for (final field in ['channelId', 'parentChannelId', 'threadChannelId']) {
    final value = row[field];
    if (value is String && value.isNotEmpty) yield value;
  }
}

bool rowDeepEquals(Object? a, Object? b) {
  if (identical(a, b)) return true;
  if (a is Map && b is Map) {
    if (a.length != b.length) return false;
    for (final entry in a.entries) {
      if (!b.containsKey(entry.key) ||
          !rowDeepEquals(entry.value, b[entry.key])) {
        return false;
      }
    }
    return true;
  }
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!rowDeepEquals(a[i], b[i])) return false;
    }
    return true;
  }
  return a == b;
}

/// Reuse the current row object wherever the accepted content is unchanged so
/// identity-fenced row actions, keyed elements and their state survive a
/// background reconcile.
List<Map<String, dynamic>> stabilizeRows(
  List<Map<String, dynamic>> next,
  List<Map<String, dynamic>> current,
  String? Function(Map row) keyOf,
) {
  final byKey = <String, Map<String, dynamic>>{};
  for (final row in current) {
    final key = keyOf(row);
    if (key != null) byKey.putIfAbsent(key, () => row);
  }
  return [
    for (final row in next)
      switch (keyOf(row)) {
        final key? when byKey[key] != null && rowDeepEquals(byKey[key], row) =>
          byKey[key]!,
        _ => row,
      },
  ];
}

/// Web inboxRowPosition compares display positions within the same row.
/// A read cursor can already cover a message the preview does not show.
bool olderActivityDisplay(Map served, Map shown) {
  if (!const {'channel', 'dm', 'thread'}.contains(served['kind']) ||
      activityScopeId(served) == null ||
      activityItemKey(served) != activityItemKey(shown) ||
      ActivityDoneState.isJoint(served) ||
      ActivityDoneState.isJoint(shown)) {
    return false;
  }
  final next = canonicalUint64(served['latestActivitySeq']);
  final current = canonicalUint64(shown['latestActivitySeq']);
  return next != null && current != null && next < current;
}

/// Restore only retained rows by time. Keep the server order of the others.
void placeKeptActivityRows(
  List<Map<String, dynamic>> rows,
  Iterable<Map<String, dynamic>> kept,
) {
  DateTime? time(Map row) {
    final value = row['lastActivityAt'] ?? row['lastMessageAt'];
    return value is String ? DateTime.tryParse(value) : null;
  }

  for (final row in kept.toList().reversed) {
    final at = time(row);
    final index = at == null
        ? 0
        : rows.indexWhere((other) => !(time(other)?.isAfter(at) ?? false));
    rows.insert(index < 0 ? rows.length : index, row);
  }
}

/// The newest activity frontier a row is known to contain.
BigInt? activityFrontier(Map row) {
  final frontier = row['readState'];
  final latest = frontier is Map ? frontier['latestActivity'] : null;
  final authority = latest is Map ? canonicalUint64(latest['seq']) : null;
  final display = canonicalUint64(row['latestActivitySeq']);
  if (authority == null) return display;
  if (display == null) return authority;
  return authority > display ? authority : display;
}

int _count(Object? value) => value is num ? value.toInt() : 0;

/// The page publishes projected counts and previews together. Rows held
/// ahead by a live message are not proof of what the server delivered.
class ActivityPageAnswer extends MapView {
  ActivityPageAnswer(super.map, this.delivered, {this.readTicket});

  final List<Map<String, dynamic>>? delivered;

  /// `SourceActivityUnreadStore.beginRead()` of the request this answers.
  final int? readTicket;
}

/// Result of reconciling an accepted first window with the rows on screen.
class ActivityReconcile {
  const ActivityReconcile(this.rows, this.unreadDelta);
  final List<Map<String, dynamic>> rows;

  /// Unread retained from newer local rows that the response predates.
  final int unreadDelta;
}

/// Task handoffs are current server state, independent of the reply frontier.
Map<String, dynamic> withServedTaskWaiting(
  Map<String, dynamic> kept,
  Map<String, dynamic> served,
) {
  final waiting = served['waiting'];
  if (kept['conversationKind'] != 'task' ||
      rowDeepEquals(kept['waiting'], waiting)) {
    return kept;
  }
  final next = {...kept}..remove('waiting');
  if (waiting != null) next['waiting'] = waiting;
  return next;
}

/// A live message can lead the Activity list only within its lag window.
typedef ActivityLiveFrontier = ({BigInt seq, DateTime until});

/// Forget expired live positions before checking omitted rows. The same
/// answer must be able to replace those previews during reconciliation.
Set<String> expireActivityFrontiers(
  Map<String, ActivityLiveFrontier> frontiers,
  DateTime Function()? clock,
) {
  if (frontiers.isEmpty) return const {};
  final now = clock?.call() ?? DateTime.now();
  final expired = <String>{};
  frontiers.removeWhere((key, f) {
    if (!now.isAfter(f.until)) return false;
    expired.add(key);
    return true;
  });
  return expired;
}

/// Source loadInbox background reset: keep newer locally received activity
/// (preserveNewerThreadActivity), keep the already loaded tail of the
/// unfiltered window (preserveLoadedInboxTail), de-duplicate by item key and
/// reuse unchanged row objects.
ActivityReconcile reconcileActivityWindow({
  required List<Map<String, dynamic>> incoming,
  required List<Map<String, dynamic>> current,
  required bool hasMore,
  required bool preserveTail,
  required Map<String, ActivityLiveFrontier> localFrontiers,
  Set<String> expiredLive = const {},
  String? Function(Map row) keyOf = activityItemKey,
  bool newestFirst = true,
}) {
  final currentByKey = <String, Map<String, dynamic>>{};
  for (final row in current) {
    final key = keyOf(row);
    if (key != null) currentByKey.putIfAbsent(key, () => row);
  }
  var unreadDelta = 0;
  final refreshed = <Map<String, dynamic>>[], newer = <Map<String, dynamic>>[];
  for (final row in incoming) {
    final key = keyOf(row);
    final local = key == null ? null : localFrontiers[key];
    final existing = key == null ? null : currentByKey[key];
    final served = local == null ? null : activityFrontier(row);
    // A live-only preview stops leading after its lag window.
    if (existing == null ||
        expiredLive.contains(key) ||
        !olderActivityDisplay(row, existing) &&
            (local == null || served != null && served >= local.seq)) {
      if (key != null) localFrontiers.remove(key);
      refreshed.add(row);
      continue;
    }
    // The response predates activity this client already presented.
    unreadDelta += _count(existing['unreadCount']) - _count(row['unreadCount']);
    (newestFirst ? newer : refreshed).add(withServedTaskWaiting(existing, row));
  }
  if (newer.isNotEmpty) {
    // Keep the presented order when timestamps tie or are absent.
    final currentOrder = {
      for (final (index, key) in currentByKey.keys.indexed) key: index,
    };
    newer.sort(
      (a, b) => currentOrder[keyOf(a)]!.compareTo(currentOrder[keyOf(b)]!),
    );
    placeKeptActivityRows(refreshed, newer);
  }
  final seen = <String>{};
  final merged = <Map<String, dynamic>>[];
  void add(Map<String, dynamic> row) {
    final key = keyOf(row);
    if (key != null && !seen.add(key)) return;
    merged.add(row);
  }

  refreshed.forEach(add);
  if (preserveTail && hasMore && current.length > refreshed.length) {
    current.forEach(add);
  }
  return ActivityReconcile(stabilizeRows(merged, current, keyOf), unreadDelta);
}

/// Read-state socket facts can precede their ledger update. A version already
/// adjudicated by the ledger cannot override a newer manual unread cursor.
Map<String, int> activityReadFacts(
  Map payload, {
  Map<String, int> knownVersions = const {},
}) => {
  for (final update in [
    if (payload['scopes'] is List) ...payload['scopes'] as List,
    if (payload['scopeId'] is String) payload,
  ])
    if (update is Map &&
        update['scopeId'] is String &&
        update['maxReadSeq'] is int &&
        (knownVersions[update['scopeId']] == null ||
            update['readStateVersion'] is int &&
                update['readStateVersion'] > knownVersions[update['scopeId']]!))
      update['scopeId'] as String: update['maxReadSeq'] as int,
};

/// The accepted read-state version of each listed row's scope.
Map<String, int> activityKnownVersions(
  Iterable<Map<String, dynamic>> rows,
  ReadStateLedger ledger,
  RaftClient client,
) => {
  if (client.serverId case final server?)
    for (final row in rows)
      if (activityScopeId(row) case final String scope)
        if (ledger.state(server, client.user?.id ?? '', scope) case {
          'readStateVersion': final int version,
        })
          scope: version,
};

/// Source applyReadStateProjection for a fully read scope: a read frontier at
/// or beyond the row's newest known activity clears its unread presentation.
/// Partial reads are left to the canonical reconcile.
Map<String, dynamic> projectFullyRead(
  Map<String, dynamic> row,
  BigInt? maxReadSeq, {
  int? readStateVersion,
}) {
  if (maxReadSeq == null || _count(row['unreadCount']) == 0) return row;
  if (activityUnreadCountOwnsCursor(row, maxReadSeq, readStateVersion)) {
    return row;
  }
  final latest = activityFrontier(row);
  if (latest == null || maxReadSeq < latest) return row;
  return {
    ...row,
    'unreadCount': 0,
    'firstUnreadMessageId': null,
    'firstMentionMessageId': null,
    'hasMention': false,
  };
}

/// A positive count already accepted at this cursor/version cannot be cleared
/// by comparing the same cursor with an older Activity preview. Its unread
/// message may not have reached that preview yet. A newer read-state version
/// or a strictly greater known read cursor can supersede the count.
bool activityUnreadCountOwnsCursor(
  Map row,
  BigInt maxReadSeq,
  int? readStateVersion,
) {
  if (readStateVersion == null || _count(row['unreadCount']) <= 0) return false;
  final state = row['readState'];
  if (state is! Map || state['kind'] != 'present') return false;
  final version = state['readStateVersion'];
  final cursor = canonicalWireSeq(state['maxReadSeq']);
  return version is int &&
      cursor != null &&
      (version > readStateVersion ||
          version == readStateVersion && cursor >= maxReadSeq);
}

String? _seqString(Object? value) => value is int && value >= 0
    ? '$value'
    : value is String && canonicalUint64(value) != null
    ? value
    : null;

/// Source receiveThreadReply, extended to channel/DM rows: a live message
/// strictly newer than the row's frontier advances that row's preview. Returns
/// null when the message does not advance any loaded row.
Map<String, dynamic>? advanceActivityRow(
  Map<String, dynamic> row,
  Map message,
) {
  final kind = row['kind'];
  if (kind == 'mention_action') return null;
  final id = message['id'], channel = message['channelId'];
  if (id is! String || channel is! String || activityScopeId(row) != channel) {
    return null;
  }
  final thread = kind == 'thread';
  if ((thread ? row['latestActivityMessageId'] : row['lastMessageId']) == id) {
    return null;
  }
  final incoming = _seqString(message['seq']);
  final current = activityFrontier(row);
  if (current != null) {
    // Fail closed: only a safe, strictly newer seq advances an activated row.
    final next = incoming == null ? null : canonicalUint64(incoming);
    if (next == null || next <= current) return null;
  }
  final senderName =
      message['senderName'] ??
      message['senderDisplayName'] ??
      (message['sender'] is Map
          ? (message['sender'] as Map)['displayName'] ??
                (message['sender'] as Map)['name']
          : null);
  final at = message['createdAt'];
  return {
    ...row,
    if (thread) ...{
      'latestActivityPreview': message['content'],
      'latestActivitySenderType': message['senderType'],
      'latestActivitySenderId': message['senderId'],
      'latestActivitySenderName': senderName,
      'latestActivityMessageId': id,
      'replyCount': _count(row['replyCount']) + 1,
      'lastActivityAt': ?at,
      'lastReplyAt': ?at,
    } else ...{
      'lastMessagePreview': message['content'],
      'lastMessageSenderType': message['senderType'],
      'lastMessageSenderId': message['senderId'],
      'lastMessageSenderName': senderName,
      'lastMessageId': id,
      'lastMessageAt': ?at,
    },
    'latestActivitySeq': incoming ?? row['latestActivitySeq'],
  };
}

/// The channel groups of an accepted inbox window; a window without `groups`
/// keeps [previous], and the selected channel survives with a zero count.
List<Map<String, dynamic>> activityWindowGroups(
  Map value,
  List<Map<String, dynamic>> previous,
  String? selectedId,
) {
  if (value['groups'] is! List) return previous;
  final selected = previous
      .where((g) => g['channelId'] == selectedId)
      .firstOrNull;
  final next = (value['groups'] as List)
      .whereType<Map>()
      .map((g) => Map<String, dynamic>.from(g))
      .toList();
  if (selected != null && !next.any((g) => g['channelId'] == selectedId)) {
    next.add({...selected, 'count': 0});
  }
  return next;
}
