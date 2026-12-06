// The order of the Activity list. Intentional divergence from Web (Kevin,
// #396): Web sorts by each row's last activity (`sortInboxRowsByTime`), so a
// row moves whenever any message lands in it, including the reader's own reply
// and a server answer that lags a live message. Here a row's place is the
// moment it last turned from read to unread: more messages in an unread row, a
// read, a reply, a reaction or a refetch never move it.

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:raft_sync/raft_sync.dart' show canonicalUint64;

import '../data/resource_row_reconcile.dart'
    show activityItemKey, activityScopeId;
import 'activity_day_groups.dart';

/// Where each Activity row sorts, for one workspace identity. Lives beside the
/// workspace, so leaving the list for a conversation and coming back keeps the
/// order. Not persisted: a cold start begins from the server's order.
class _RowFacts {
  _RowFacts(Map<String, dynamic> row)
    : key = activityItemKey(row),
      at = activityRowTime(row),
      unread = (row['unreadCount'] as num? ?? 0) > 0,
      sender = _userSender(row),
      scope = activityScopeId(row),
      seq = canonicalUint64(row['latestActivitySeq']);
  final String? key;
  final DateTime? at;
  final bool unread;

  /// The row's read scope and the seq of the activity it shows: what a read
  /// cursor is judged against ([ActivitySurfaceOrder.observe]). Both null for
  /// a row that is not a conversation (an object or mention row).
  final String? scope;
  final BigInt? seq;

  /// The user who wrote the row's newest activity; null when an agent or the
  /// system did, or it is unknown.
  final Object? sender;

  static Object? _userSender(Map<String, dynamic> row) {
    final (type, id) = switch (row) {
      {'kind': 'object', 'latestEvent': {'actor': final Map actor}} => (
        actor['type'],
        actor['id'],
      ),
      {'latestActivitySenderId': final Object id} => (
        row['latestActivitySenderType'],
        id,
      ),
      _ => (row['lastMessageSenderType'], row['lastMessageSenderId']),
    };
    return type == null || type == 'user' ? id : null;
  }
}

class ActivitySurfaceOrder {
  ActivitySurfaceOrder._();

  /// Read once per row map: rows are replaced, not changed, when they change.
  static final _facts = Expando<_RowFacts>();
  static _RowFacts _of(Map<String, dynamic> row) =>
      _facts[row] ??= _RowFacts(row);

  static final _owners = Expando<ActivitySurfaceOrder>();
  static ActivitySurfaceOrder of(Object workspace) =>
      _owners[workspace] ??= ActivitySurfaceOrder._();

  Object? _identity;

  /// The reader: their own message never surfaces a row, even when an answer
  /// that predates their read still counts the row unread.
  String? _viewer;

  /// Where each row sorts: the time it first appeared or last went from read
  /// to unread, then a rank that breaks ties of that time (a later move above
  /// an earlier one, a cold or next-page row below every move, in list order).
  final _surfaced = <String, ActivitySortKey>{};
  int _moves = 0, _listed = 0;

  /// Whether each row was unread when last observed.
  final _unread = <String, bool>{};

  /// The activity time of each read [noteReads] learned that the list has not
  /// seen yet: until it does, the list's own older copy of the row claiming
  /// unread at or before that time is stale and cannot undo the read.
  final _readElsewhere = <String, DateTime>{};

  /// The scope and activity seq each unread row last showed the list. A read
  /// cursor at or past that seq has read everything that put the row where it
  /// sits, so the row's next message is a move ([observe]'s `readThrough`).
  /// A row past the first page of every accepted window never comes back read
  /// ([noteReads] sees no row for it at all), and the read ledger is the only
  /// source that holds that read.
  final _unreadSeen = <String, ({String scope, BigInt seq})>{};

  /// Moves held while the reader touches or scrolls the list.
  final _pending = <String, ActivitySortKey>{};

  List<Map<String, dynamic>>? _observed;
  bool _observedHeld = false;

  /// Bumped whenever a row's sort time changes.
  int get revision => _revision;
  int _revision = 0;

  bool get hasPending => _pending.isNotEmpty;

  /// The reader is touching or scrolling the list (ActivitySurfaceHold):
  /// moves wait for [flush].
  bool holding = false;

  /// Rows that moved while the reader was at the top, each animated into place
  /// by ActivityRowArrival in the frame that moves it; cleared after that
  /// frame, so a row built later (scrolled to, filtered in) does not.
  final arriving = <String>{};

  /// Whether rows that move now grow into place (ActivitySurfaceHold: the list
  /// is at the top and animates).
  bool Function() arrivals = _never;
  static bool _never() => false;

  void _arrive(Set<String> moved) {
    if (moved.isEmpty || !arrivals()) return;
    if (arriving.isEmpty) {
      SchedulerBinding.instance.addPostFrameCallback((_) => arriving.clear());
    }
    arriving.addAll(moved);
  }

  /// Starts over for another principal, server or role ([viewer] is the
  /// principal's user id).
  void bind(Object? identity, {required String? viewer}) {
    if (identity == _identity) return;
    _identity = identity;
    _viewer = viewer;
    _surfaced.clear();
    _unread.clear();
    _readElsewhere.clear();
    _unreadSeen.clear();
    _pending.clear();
    arriving.clear();
    _observed = null;
    _revision++;
  }

  /// Learns the accepted [rows]. A row seen for the first time sorts by its
  /// activity time (so a cold start keeps the server's order); a row that
  /// turns from read to unread sorts by the time of that activity. While
  /// [holding], such moves wait for [flush], except a new row that lands
  /// below every row already listed (the next page); unheld, every waiting
  /// move applies.
  ///
  /// [readThrough] is the read ledger's cursor for a row's scope, the only
  /// source of a read of a row no accepted window carries (it sits past their
  /// first page). Web reads every row's read seq from the same ledger
  /// (store/inboxRowReadSeq.ts `takeLedgerReadEvents`, folded before every
  /// answer merge).
  void observe(
    List<Map<String, dynamic>> rows, {
    BigInt? Function(String scope)? readThrough,
  }) {
    final hold = holding;
    if (identical(rows, _observed) && hold == _observedHeld) return;
    _observed = rows;
    _observedHeld = hold;
    DateTime? floor;
    for (final row in rows) {
      final key = _of(row).key;
      final at = key == null ? null : _surfaced[key]?.$1;
      if (at != null && (floor == null || at.isBefore(floor))) floor = at;
    }
    var changed = false;
    final moved = <String>{};
    for (final row in rows) {
      final facts = _of(row);
      final key = facts.key, at = facts.at, unread = facts.unread;
      if (key == null || at == null) continue;
      final readAt = _readElsewhere[key];
      if (readAt != null) {
        if (unread && !at.isAfter(readAt)) continue;
        _readElsewhere.remove(key);
      }
      var wasUnread = _unread[key];
      if (wasUnread == true && _readPast(key, readThrough)) wasUnread = false;
      _unread[key] = unread;
      final scope = facts.scope, seq = facts.seq;
      if (unread && scope != null && seq != null) {
        _unreadSeen[key] = (scope: scope, seq: seq);
      }
      final known = _surfaced[key];
      final appended = known == null && (floor == null || !at.isAfter(floor));
      if (known != null &&
          !(wasUnread == false &&
              unread &&
              at.isAfter(known.$1) &&
              facts.sender != _viewer)) {
        // Read again before a held move applied: the reader has seen it.
        if (!unread) _pending.remove(key);
        continue;
      }
      final next = (at, appended ? --_listed : ++_moves);
      if (hold && !appended) {
        _pending[key] = next;
      } else {
        _pending.remove(key);
        _surfaced[key] = next;
        changed = true;
        if (!appended) moved.add(key);
      }
    }
    // Unheld, no move waits: one held before (the list closed under a
    // finger) applies now, unless its row was read meanwhile.
    if (!hold && _pending.isNotEmpty) {
      _pending.removeWhere((key, _) => _unread[key] == false);
      _surfaced.addAll(_pending);
      _pending.clear();
      changed = true;
    }
    if (changed) _revision++;
    _arrive(moved);
  }

  /// Whether the read ledger has read everything the list last saw of [key]
  /// while it was unread ([_unreadSeen]).
  bool _readPast(String key, BigInt? Function(String scope)? readThrough) {
    final seen = _unreadSeen[key];
    if (readThrough == null || seen == null) return false;
    final read = readThrough(seen.scope);
    return read != null && read >= seen.seq;
  }

  /// Learns the rows of [rows] that are read, from a source other than the
  /// list (the workspace's Activity store), so a read the list never saw (it
  /// was closed or filtered) still makes the next unread a move. A held move
  /// of a row read meanwhile is dropped.
  void noteReads(Iterable<Map<String, dynamic>> rows) {
    for (final row in rows) {
      if ((row['unreadCount'] as num? ?? 0) > 0) continue;
      final key = activityItemKey(row), at = activityRowTime(row);
      if (key == null || at == null || _unread[key] != true) continue;
      _unread[key] = false;
      _readElsewhere[key] = at;
      _pending.remove(key);
    }
  }

  /// Applies the held moves. Returns the keys of the rows that moved.
  Set<String> flush() {
    if (_pending.isEmpty) return const {};
    final moved = _pending.keys.toSet();
    _surfaced.addAll(_pending);
    _pending.clear();
    _observed = null;
    _revision++;
    _arrive(moved);
    return moved;
  }

  /// Where [row] sorts, newest first. Null for a new row held back (it shows
  /// once the moves apply) and for a row with no readable time.
  ActivitySortKey? sortKey(Map<String, dynamic> row) {
    final facts = _of(row);
    final key = facts.key, at = facts.at;
    if (key != null) {
      final known = _surfaced[key];
      if (known != null) return known;
      if (_pending.containsKey(key)) return null;
    }
    return at == null ? null : (at, 0);
  }

  /// [activityItemKey] of [row], read once per row map.
  String? keyOf(Map<String, dynamic> row) => _of(row).key;

  /// The time [row] groups by ([sortKey]).
  DateTime? sortTime(Map<String, dynamic> row) => sortKey(row)?.$1;

  /// Whether [row] is a new row held back until the moves apply.
  bool held(Map<String, dynamic> row) {
    final key = _of(row).key;
    return key != null &&
        !_surfaced.containsKey(key) &&
        _pending.containsKey(key);
  }

  @visibleForTesting
  DateTime? surfacedAt(String key) => _surfaced[key]?.$1;
}

/// Where an Activity row sorts ([ActivitySurfaceOrder.sortKey]): a time, then
/// a rank among rows of that time; greater sorts first.
typedef ActivitySortKey = (DateTime, int);

/// Newest first: negative when [a] sorts before [b]. Null (no readable time)
/// sorts last.
int compareActivitySortKeys(ActivitySortKey? a, ActivitySortKey? b) {
  if (a == null || b == null) return (a == null ? 1 : 0) - (b == null ? 1 : 0);
  final byTime = b.$1.compareTo(a.$1);
  return byTime != 0 ? byTime : b.$2.compareTo(a.$2);
}
