// Source: packages/web/src/store/inboxInPlaceUnread.ts at v1.24.0-source.1
// Source: packages/web/src/store/applyReadStateUpdate.ts at v1.24.0-source.1
// Source: packages/web/src/store/inboxStore.ts at v1.24.0-source.1
//   (receiveThreadReply, receiveChannelMessage, preserveNewer*Activity)
import 'package:raft_sync/raft_sync.dart'
    show canonicalUint64, canonicalWireSeq;

import 'inbox_counted_ids.dart';
import 'resource_row_reconcile.dart';
import 'unread_eligibility.dart';

/// What a live message does to its row's unread, decided where it arrives
/// (Web `InboxLiveUnread`): one more unread (not the person's own, not read on
/// screen, not already read), and whether it @-mentions the person.
///
/// Only the half that depends on the reader's situation. Which kinds of
/// message count at all is [rowUnreadCounts].
class LiveUnread {
  const LiveUnread({required this.counts, required this.mention, this.viewer});
  final bool counts, mention;

  /// The person reading (a system line they caused does not count on any row).
  final String? viewer;
}

/// `POST /feature-flags/evaluate` key of Web step 3a (server-scoped, default off).
const inboxReadInplaceFlagKey = 'inbox_read_inplace_v1';

/// Whether ordinary rows move by the whole people rule, as task rows do.
const peopleActivityRowsFlagKey = 'people_activity_rows_v0';

/// The unread fields a live message moves on a row.
const inPlaceUnreadKeys = [
  'unreadCount',
  'hasMention',
  'firstUnreadMessageId',
  'firstMentionMessageId',
];

int _count(Object? value) => value is num ? value.toInt() : 0;

/// The unread fields of a row, for a served row still behind one patched in
/// place (Web `inPlaceUnreadOf`).
Map<String, dynamic> inPlaceUnreadOf(Map row) => {
  for (final key in inPlaceUnreadKeys) key: row[key],
};

/// A newer message can reach Activity before an already accepted read does.
/// On a read-behind answer, keep the unread fields shown at the same message
/// when the older cursor would only add already-read messages.
Map<String, dynamic> keepActivityUnreadOverReadBehind(
  Map<String, dynamic> row,
  Map<String, dynamic>? shown,
  Map<String, dynamic>? accepted,
) {
  final state = row['readState'];
  if (state is! Map || state['kind'] != 'present') return row;
  final servedVersion = state['readStateVersion'];
  final localVersion = accepted?['readStateVersion'];
  final localSeq = canonicalWireSeq(accepted?['maxReadSeq']);
  final servedSeq = canonicalUint64(state['maxReadSeq']);
  final latest = state['latestActivity'];
  final latestSeq = latest is Map ? canonicalUint64(latest['seq']) : null;
  if (servedVersion is! int ||
      localVersion is! int ||
      localVersion <= servedVersion ||
      servedSeq == null ||
      localSeq == null ||
      latestSeq == null ||
      localSeq <= servedSeq ||
      localSeq >= latestSeq) {
    return row;
  }
  final key = activityItemKey(row);
  final displaySeq = canonicalUint64(row['latestActivitySeq']);
  if (shown == null ||
      key == null ||
      key != activityItemKey(shown) ||
      displaySeq == null ||
      canonicalUint64(shown['latestActivitySeq']) != displaySeq ||
      _count(shown['unreadCount']) > _count(row['unreadCount'])) {
    return row;
  }
  final unread = inPlaceUnreadOf(shown);
  return unread.entries.every((field) => row[field.key] == field.value)
      ? row
      : {...row, ...unread};
}

/// Web `peopleRowMessageMoves`. The caller enables the full rule for task
/// rows and for ordinary rows when the reader's server enables the flag.
bool quietLineLeavesActivityRow(
  Map message,
  String? viewer, {
  bool fullRule = false,
}) {
  if (viewer == null || !fullRule && message['quietForPeople'] != true) {
    return false;
  }
  if (message['senderType'] == 'user' && message['senderId'] == viewer) {
    return false;
  }
  final mentions = message['mentions'];
  if (mentions is List &&
      mentions.whereType<Map>().any(
        (entry) => entry['type'] == 'user' && entry['id'] == viewer,
      )) {
    return false;
  }
  return !peopleActivityKind(message);
}

bool isTaskActivityRow(Map row) =>
    row['kind'] == 'task' || row['conversationKind'] == 'task';

/// [personUnreadCounts] on one Activity row: a task conversation's row counts
/// chat only (Web `countsTowardTaskConversationUnread`), and a line the event
/// could not prove does not count here because the row's re-read brings the
/// server's number.
///
/// Apart from the task rule the row's kind does not enter it. A channel or DM
/// row counts a system line exactly as a thread row does, because one rule
/// serves the count on every row, pinned by the agreed contract cases
/// `predicate_channel_own_caused_system`, `predicate_dm_own_caused_system`,
/// `predicate_channel_uncounted_subtype` and
/// `predicate_channel_agent_only_line`.
bool rowUnreadCounts(Map row, Map message, String? viewer) {
  final type = message['messageType'];
  if (row['conversationKind'] == 'task' && type != null && type != 'chat') {
    return false;
  }
  return personUnreadCounts(message, viewer: viewer) ?? false;
}

/// The unread fields of a row a live message advanced (Web
/// `liveUnreadFields`). An unfollowed thread row counts nothing, and a thread
/// row or reply without a seq is left to the re-read.
Map<String, dynamic> liveUnreadFields(Map row, Map message, LiveUnread? live) {
  if (live == null || (!live.counts && !live.mention)) return const {};
  if (row['kind'] == 'thread' &&
      (row['isFollowing'] == false ||
          row['latestActivitySeq'] == null ||
          canonicalWireSeq(message['seq']) == null)) {
    return const {};
  }
  final counts = live.counts && rowUnreadCounts(row, message, live.viewer);
  final unread = _count(row['unreadCount']);
  return {
    if (counts) 'unreadCount': unread + 1,
    if (counts && unread == 0) 'firstUnreadMessageId': message['id'],
    if (live.mention) 'hasMention': true,
    if (live.mention && row['hasMention'] != true)
      'firstMentionMessageId': message['id'],
  };
}

/// A live message at or below its row's seq (it came after a newer one): the
/// unread fields to apply when the row has not counted it since its last served
/// answer, else null. Only the unread fields: preview, order and seq stay.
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
  // Read already (another device's read, accepted here).
  if (readSeq != null && seq <= readSeq) return null;
  final fields = liveUnreadFields(row, message, live);
  return fields.isEmpty ? null : fields;
}

/// Web `readPersistedSkipsReread` (step 3a, `inbox_read_inplace_v1`): a
/// persisted read of a listed row that still shows the read sends no re-read.
/// Needs the flag on, a settled list and the row listed with no unread. A row
/// not listed, or one showing unread again, re-reads as before.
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

/// Web `clearActivityRowReadThrough`: a read this client cannot project (the
/// conversation's messages are not loaded here: read on another device) still
/// clears its Activity row when it covers the row's latest message. Covered =
/// the row's read-state frontier (the cursor's seq domain) and its display
/// seq, which a live reply advances, are both at or below the read. A row with
/// a newer message, or a read the server says leaves some unread, keeps its
/// count for the re-read. Returns the cleared row, or null when unchanged.
Map<String, dynamic>? clearedByReadThrough(
  Map<String, dynamic> row, {
  required BigInt maxReadSeq,
  required bool markedUnread,
  int? unreadCount,
}) {
  if (markedUnread || (unreadCount ?? 0) > 0) return null;
  if (!readCoversActivityFrontiers(row, maxReadSeq)) return null;
  return clearActivityUnreadFields(row);
}

/// Both the server's readable frontier and any newer displayed message must
/// be covered before a server read can clear this row.
bool readCoversActivityFrontiers(Map row, BigInt maxReadSeq) {
  if (row['kind'] == 'mention_action') return false;
  final frontier = row['readState'];
  final latest = frontier is Map && frontier['latestActivity'] is Map
      ? canonicalUint64((frontier['latestActivity'] as Map)['seq'])
      : null;
  final display = canonicalUint64(row['latestActivitySeq']);
  return latest != null &&
      display != null &&
      latest <= maxReadSeq &&
      display <= maxReadSeq;
}

/// Clears a row's unread count and message markers once the caller knows
/// its activity has been read. Unchanged rows retain their identity.
Map<String, dynamic>? clearActivityUnreadFields(Map<String, dynamic> row) {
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

/// Result of applying a live message to one list of rows.
typedef InPlaceApplied = ({List<Map<String, dynamic>> rows, int delta});

/// The in-place unread state of one Activity window owner: the counted-ids
/// ledger and the local high-water that keeps a served row still behind a row
/// patched in place from flickering its unread back (Web
/// `inboxChannelActivityHighWater` / `inboxThreadActivityHighWater`).
class InboxInPlaceUnread {
  /// The stale-list bound (Web INBOX_LOCAL_MUTATION_HOLD_MS): an answer later
  /// than this is not lag any more.
  static const hold = Duration(seconds: 90);

  final counted = InboxCountedIds();
  final _highWater = <String, ({BigInt seq, DateTime until, bool hasUnread})>{};

  void reset() {
    counted.reset();
    _highWater.clear();
  }

  bool holdsFrontier(Map row, DateTime now) {
    final local = _highWater[activityScopeId(row)];
    return local != null &&
        !now.isAfter(local.until) &&
        canonicalUint64(row['latestActivitySeq']) == local.seq;
  }

  /// Patches [message]'s row of [rows] in place (Web `receiveChannelMessage` /
  /// `receiveThreadReply`). Null when no loaded row is touched. The caller
  /// patches every list it shows, then calls [noteApplied] once.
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
    if (quietLineLeavesActivityRow(
      message,
      live.viewer,
      fullRule: isTaskActivityRow(row),
    )) {
      return null;
    }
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
      if (local != null && local.seq == current) {
        _highWater[scope] = (
          seq: local.seq,
          until: local.until,
          hasUnread: true,
        );
      }
      return (
        rows: [...rows]..[at] = next,
        delta: _count(next['unreadCount']) - _count(row['unreadCount']),
      );
    }
    final advanced = advanceActivityRow(row, message);
    if (advanced == null) return null;
    final unread = liveUnreadFields(row, message, live);
    final next = {...advanced, ...unread};
    _highWater[scope] = (
      seq: incoming,
      until: now.add(hold),
      hasUnread: unread.isNotEmpty || _highWater[scope]?.hasUnread == true,
    );
    final moved = newestFirst
        ? [next, ...rows.take(at), ...rows.skip(at + 1)]
        : ([...rows]..[at] = next);
    return (
      rows: moved,
      delta: _count(next['unreadCount']) - _count(row['unreadCount']),
    );
  }

  /// A live message was applied to its row(s). False when the row's counted
  /// set is full: ask for a re-read.
  bool noteApplied(Map message) {
    final scope = message['channelId'], id = message['id'];
    final seq = canonicalWireSeq(message['seq']);
    if (scope is! String || id is! String || seq == null) return true;
    return counted.noteCounted(scope, id, seq);
  }

  /// A served window ([served]) over the rows shown ([current]): a served row
  /// still behind a row patched in place stays as the live message left it,
  /// with its unread, and where it put it (Web `preserveNewer*Activity` with
  /// `inPlaceUnreadOf`). Returns the rows and the unread they add over [served].
  ///
  /// Only a server answer shows that the server reached a held row's message:
  /// a [localWindow] (rows this client already shows, after a read, Done or
  /// follow made here) keeps every hold, as Web's markRead leaves the
  /// high-water of its rows alone.
  ({List<Map<String, dynamic>> rows, int delta}) keepAhead(
    List<Map<String, dynamic>> served,
    List<Map<String, dynamic>> current, {
    required DateTime now,
    bool newestFirst = true,
    bool localWindow = false,
  }) {
    if (current.isEmpty) return (rows: served, delta: 0);
    final shown = {for (final row in current) ?activityScopeId(row): row};
    var delta = 0;
    final kept = <Map<String, dynamic>>{};
    final rows = [
      for (final row in served)
        () {
          final scope = row['kind'] == 'mention_action'
              ? null
              : activityScopeId(row);
          final local = scope == null ? null : _highWater[scope];
          final here = shown[scope];
          final seen = canonicalUint64(row['latestActivitySeq']);
          if (!localWindow &&
              scope != null &&
              here != null &&
              seen != null &&
              seen < (counted.deliveredPosition(scope) ?? seen) &&
              olderActivityDisplay(row, here)) {
            final next = withServedTaskWaiting(here, row);
            delta += _count(next['unreadCount']) - _count(row['unreadCount']);
            kept.add(next);
            return next;
          }
          if (local == null) return row;
          final reached = seen != null && seen >= local.seq;
          if (here == null ||
              canonicalUint64(here['latestActivitySeq']) != local.seq ||
              now.isAfter(local.until) ||
              seen == null ||
              reached) {
            if (!reached || !localWindow) _highWater.remove(scope);
            return row;
          }
          // The row as the live message left it, over the served frontier
          // and with any locally updated unread fields.
          final retained = {
            ...here,
            if (row.containsKey('readState')) 'readState': row['readState'],
            if (!local.hasUnread) ...inPlaceUnreadOf(row),
          };
          final next = localWindow
              ? retained
              : withServedTaskWaiting(retained, row);
          delta += _count(next['unreadCount']) - _count(row['unreadCount']);
          kept.add(next);
          return next;
        }(),
    ];
    if (!newestFirst || kept.isEmpty) return (rows: rows, delta: delta);
    rows.removeWhere(kept.contains);
    placeKeptActivityRows(rows, kept);
    return (rows: rows, delta: delta);
  }
}
