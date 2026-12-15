import 'dart:async';

import 'package:raft_client/raft_client.dart';
import 'package:raft_sync/raft_sync.dart';

import 'inbox_in_place_unread.dart'
    show
        clearActivityUnreadFields,
        LiveUnread,
        keepActivityUnreadOverReadBehind;
import 'mark_unread_outcome.dart';
import 'marked_unread_flags.dart';
import 'read_write_queue.dart';
import 'resource_row_reconcile.dart';
import 'source_read_all_transport.dart';
import 'unread_eligibility.dart';
import 'user_activity.dart';

/// Read cursors and unread projections for one workspace receiver.
///
/// A borrowed presentation keeps its own projections and local storage, but
/// reads the source's effective cursor through the supplied port. Controller
/// entrypoints retain source dispatch, visibility policy and event ordering.
class ConversationReadRepository {
  ConversationReadRepository(
    this.client, {
    required this._readState,
    required this._revokedChannels,
    required this._channelId,
    required this._threadChannelId,
    required this._allowsIdleLiveRead,
    required this._mayMarkRead,
    required this._ownsManualUnread,
    required this._markRead,
    required this._channelRows,
    required this._messages,
    required this._isContext,
    required this._hasNewer,
    required this._save,
    required this._changed,
    required this._prefetch,
    bool Function(String)? hasGap,
    bool Function(String)? isDiskOnly,
    Set<String>? Function(String)? visibleIds,
    int Function()? generation,
    int Function(bool)? windowGeneration,
    bool Function()? isDisposed,
    this._supportsCompanionInputRead,
    this._refreshUnread,
  }) : _hasGap = hasGap ?? _noGap,
       _isDiskOnly = isDiskOnly ?? _noReceiptWindow,
       _visibleIds = visibleIds ?? _noVisibleIds,
       _generation = generation ?? _zeroGeneration,
       _windowGeneration = windowGeneration ?? _zeroWindowGeneration,
       _isDisposed = isDisposed ?? _notDisposed;

  final RaftClient client;
  final ReadStateLedger Function() _readState;
  final Set<String> Function() _revokedChannels;
  final String? Function() _channelId, _threadChannelId;
  final bool Function() _allowsIdleLiveRead, _hasNewer;
  final bool Function(String) _mayMarkRead, _ownsManualUnread, _isContext;
  final Future<void> Function(String) _markRead;
  final List<RaftChannel> Function() _channelRows;
  final List<Map<String, dynamic>> Function(String) _messages;
  final Future<void> Function(String, String, dynamic) _save;
  final void Function() _changed;
  final Future<void> Function() _prefetch;
  final bool Function(String) _hasGap, _isDiskOnly;
  final Set<String>? Function(String) _visibleIds;
  final int Function() _generation;
  final int Function(bool) _windowGeneration;
  final bool Function() _isDisposed;
  final bool Function(String)? _supportsCompanionInputRead;
  final Future<void> Function()? _refreshUnread;

  // Existing snapshot-only callers remain valid. A receiver must supply
  // current window facts before receipt I/O is admitted.
  static bool _noReceiptWindow(String id) => true;
  static bool _noGap(String id) => false;
  static Set<String>? _noVisibleIds(String id) => null;
  static int _zeroGeneration() => 0;
  static int _zeroWindowGeneration(bool thread) => 0;
  static bool _notDisposed() => false;

  /// Reconciles unread counts through the receiver's existing refresh hook.
  Future<void> reconcileUnread() => _refreshUnread?.call() ?? refreshUnread();

  /// Marks every message in [id] read from an explicit Activity action.
  ///
  /// Unlike visible-window receipts, this covers the conversation. Request
  /// coalescing and the captured [identity] remain bound to the client.
  Future<void> markAllRead(
    String id, {
    SourceReadAllIdentity? identity,
    SourceActivityRead? activityRead,
  }) =>
      _toggle(_markAllRead(id, identity: identity, activityRead: activityRead));

  Future<void> _markAllRead(
    String id, {
    SourceReadAllIdentity? identity,
    SourceActivityRead? activityRead,
  }) async {
    final captured = identity ?? SourceReadAllIdentity.capture(client);
    if (_isDisposed() ||
        _revokedChannels().contains(id) ||
        !captured.current(client)) {
      return;
    }
    // Source markRead: the read-all going out reads the mark.
    if (holdsOpenThreadUnread(id)) releaseOpenThreadUnread();
    queue.forgetManualUnread(id);
    if (_clearMarkForRead(id)) _changed();
    final receipt = await SourceReadAllTransport.of(client)
        .readAll(id, identity: captured, activityRead: activityRead);
    if (_isDisposed() ||
        _revokedChannels().contains(id) ||
        !captured.current(client)) {
      return;
    }
    acceptReadAllAck(
      id,
      receipt,
      serverId: captured.serverId!,
      principalId: captured.principalId!,
    );
  }

  /// Source consumeReadStateSnapshotRows for a fresh channel/DM directory.
  /// Its caller supplies the raw rows that passed directory admission.
  void Function(Iterable<RaftChannel>) captureChannelListReadState() {
    final identity = SourceReadAllIdentity.capture(client);
    final ledger = _readState();
    final generationAtRequest = ledger.generation;
    final marksAtRequest = marks.snapshot();
    return (rows) {
      if (_isDisposed() || !identity.current(client)) return;
      final server = identity.serverId!, principal = identity.principalId!;
      final before = ledger.generation;
      final covered = <String>{};
      for (final row in rows) {
        final id = row.id, declaredServer = row.json['serverId'];
        final frontier = row.json['readState'];
        if (id.isEmpty ||
            declaredServer != null && declaredServer != server ||
            frontier is! Map) {
          continue;
        }
        final prior = ledger.state(server, principal, id);
        final outcome = ledger.consumeSnapshot(
          frontier,
          serverId: server,
          principalId: principal,
          scopeId: id,
          generationAtRequest: generationAtRequest,
        );
        _acceptSnapshotMark(
          id,
          frontier,
          outcome,
          prior: prior,
          generationAtRequest: generationAtRequest,
          markAtRequest: marksAtRequest[id],
        );
        if (outcome != 'accepted') continue;
        final activity = frontier['latestActivity'];
        final latest = activity is Map
            ? canonicalUint64(activity['seq'])
            : null;
        if (latest == null) continue;
        if (latest > (latestActivity[id] ?? BigInt.zero)) {
          latestActivity[id] = latest;
          queue.forgetSuppressionIfNewer(id, latest);
        }
        final hasUnread =
            (unread[id] ?? 0) > 0 ||
            mentions.contains(id) ||
            newFlags.contains(id);
        if (!hasUnread ||
            frontier['markedUnread'] == true ||
            marks.contains(id) ||
            _holdsAutoRead(id) ||
            queue.receipt(id) != null) {
          continue;
        }
        final state = ledger.state(server, principal, id)!;
        final cursor = BigInt.from(state['maxReadSeq']);
        final lastKnown = latestActivity[id] ?? latest;
        final lastLoaded = _messages(id).lastOrNull;
        if (cursor >= lastKnown &&
            (lastLoaded == null || cursor >= RaftMessage(lastLoaded).seq)) {
          covered.add(id);
          _servedReadActivity.remove(id);
        }
      }
      if (covered.isNotEmpty) {
        unread = {...unread, for (final id in covered) id: 0};
        mentions = mentions.difference(covered);
        newFlags = newFlags.difference(covered);
      }
      if (ledger.generation != before) persistReadState();
    };
  }

  /// Marks [id] unread and reconciles the receiver, even if the write fails.
  ///
  /// Source markUnread: the pending read and the 30 s floor go first, a read
  /// already in flight settles before the write, and no badge is invented
  /// before the server names an eligible message: the count is the answer's.
  /// A shown conversation stays unread while the person remains in it. The
  /// injected refresh preserves source dispatch and overrides.
  Future<void> markUnread(String id) async {
    await markUnreadWithProjection(id);
  }

  String? _openThreadUnread;

  // A companion has one top-level conversation. Keep at most one skipped
  // live arrival for its current accepted timeline.
  ({String channelId, String messageId, int generation, int window})?
  _idleCompanionRead;

  bool holdsOpenThreadUnread(String id) => _openThreadUnread == id;

  bool _holdsAutoRead(String id) =>
      holdsOpenThreadUnread(id) || queue.holdsManualUnread(id);

  bool holdsActivityUnread(String id) =>
      marks.contains(id) || _holdsAutoRead(id);

  void releaseManualUnreadWhenLeft() =>
      queue.retainManualUnreadWhere(_ownsManualUnread);

  void releaseOpenThreadUnread() => _openThreadUnread = null;

  Future<void> markOpenThreadUnread(String id) async {
    if (id != _threadChannelId()) return;
    _openThreadUnread = id;
    try {
      await markUnread(id);
    } catch (_) {
      // The corresponding Web menu reconciles without a failure toast.
    }
  }

  /// True when a versioned server acknowledgement can immediately project
  /// the row, without waiting for the asynchronously updated inbox snapshot.
  ///
  /// [onNothingUnread] runs when the server answers that nothing countable
  /// lies past the read point and the conversation stays read (Web
  /// `onNothingUnread`: a toast tells the person).
  Future<bool> markUnreadWithProjection(
    String id, {
    void Function()? onNothingUnread,
  }) =>
      _toggle(_markUnreadWithProjection(id, onNothingUnread: onNothingUnread));

  final _toggles = <Future<void>>{};

  /// Remembers a queued Mark as Read / Mark as Unread write until it settles.
  Future<T> _toggle<T>(Future<T> write) {
    final done = write.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    _toggles.add(done);
    done.whenComplete(() => _toggles.remove(done));
    return write;
  }

  /// Web `activityReadTogglesSettled`: completes once every queued per-row
  /// read or unread write (and the read cursors in flight) has settled,
  /// including ones queued while waiting. Never throws.
  Future<void> readTogglesSettled() async {
    while (true) {
      final pending = [..._toggles, ...queue.inFlightAll];
      if (pending.isEmpty) return;
      await Future.wait(
        pending.map(
          (f) => f.then<void>((_) {}, onError: (Object _, StackTrace _) {}),
        ),
      );
    }
  }

  Future<bool> _markUnreadWithProjection(
    String id, {
    void Function()? onNothingUnread,
  }) async {
    final identity = SourceReadAllIdentity.capture(client);
    if (_isDisposed() ||
        _revokedChannels().contains(id) ||
        !identity.current(client)) {
      return false;
    }
    bool current() =>
        !_isDisposed() &&
        !_revokedChannels().contains(id) &&
        identity.current(client);
    final inFlight = queue.inFlight(id);
    queue
      ..forgetAcknowledgedRead(id)
      ..forgetPending(id)
      ..forgetSuppression(id);
    final token = queue.rememberManualUnread(id, held: _ownsManualUnread(id));
    var keepHold = false;
    try {
      if (inFlight != null) await inFlight.catchError((_) {});
      if (!current()) return false;
      final answer = await client.post('/channels/$id/unread');
      if (!current()) return false;
      queue.forgetAcknowledgedRead(id);
      final outcome = resolveMarkUnreadOutcome(answer);
      if (outcome == MarkUnreadOutcome.nothing) onNothingUnread?.call();
      final result = _holdUnreadAnswer(id, answer, identity, outcome);
      keepHold = result.applied && outcome != MarkUnreadOutcome.nothing;
      return result.projected;
    } finally {
      queue.settleManualUnread(
        id,
        token,
        hold: keepHold && _ownsManualUnread(id),
      );
      if (current()) await reconcileUnread();
    }
  }

  ({bool applied, bool projected}) _holdUnreadAnswer(
    String id,
    dynamic answer,
    SourceReadAllIdentity identity,
    MarkUnreadOutcome outcome,
  ) {
    const rejected = (applied: false, projected: false);
    if (answer is! Map) return rejected;
    final count = answer['unreadCount'];
    final version = answer['readStateVersion'];
    final maxRead = canonicalWireSeq(answer['maxReadSeq']);
    if (count is! num ||
        !count.isFinite ||
        count < 0 ||
        count != count.truncate()) {
      return rejected;
    }
    if ((version != null && (version is! int || version < 0)) ||
        (answer['maxReadSeq'] != null && maxRead == null) ||
        (outcome == MarkUnreadOutcome.counted && count == 0)) {
      return rejected;
    }
    final accepted = _readState().state(
      identity.serverId!,
      identity.principalId!,
      id,
    );
    if (version is int &&
        version > 0 &&
        accepted != null &&
        accepted['readStateVersion'] > version) {
      return rejected;
    }
    var projected = false;
    if (version is int && version > 0 && maxRead != null) {
      final update = _readState().consumeUpdate(
        {
          'serverId': identity.serverId,
          'scopeId': id,
          'maxReadSeq': maxRead.toInt(),
          'readStateVersion': version,
        },
        serverId: identity.serverId!,
        principalId: identity.principalId!,
      );
      if (update == 'corrupt') return rejected;
      queue.holdReceipt(
        id,
        PendingUnreadReceipt(
          version: version,
          unreadCount: count.toInt(),
          maxReadSeq: maxRead,
        ),
      );
      projected = true;
    } else {
      queue.dropReceipt(id);
    }
    if (outcome == MarkUnreadOutcome.marked && version is int && version > 0) {
      marks.accept(id, version, true);
    }
    unread = {...unread, id: count.toInt()};
    if (count > 0) _servedReadActivity[id] = null;
    persistReadState();
    persistUnread();
    _changed();
    return (applied: true, projected: projected);
  }

  /// Projects an accepted unread acknowledgement into an Activity row while
  /// its canonical inbox snapshot still carries an older read-state version.
  /// The conversation summary and Activity inbox converge independently. A
  /// retained Activity row keeps its accepted unread count when an older inbox
  /// version arrives after the conversation receipt has already retired.
  /// No count is guessed from the read cursor or another projection's total.
  Map<String, dynamic> projectActivityReadState(
    Map<String, dynamic> row, {
    Map<String, dynamic>? retained,
    bool admitInboxFrontier = true,
  }) {
    final id = activityScopeId(row);
    final serverId = client.serverId, principal = client.user?.id;
    if (id == null || serverId == null || principal == null) return row;
    final accepted = _readState().state(serverId, principal, id);
    final held = queue.receipt(id);
    final frontier = row['readState'];
    // A fresh inbox row can carry a mark. A retained seed only presents
    // current state and cannot make its older frontier authoritative again.
    if (admitInboxFrontier) _acceptServedMark(id, frontier);
    final servedVersion = frontier is Map ? frontier['readStateVersion'] : null;
    var projected = row;
    if (held != null &&
        (accepted == null || accepted['readStateVersion'] <= held.version) &&
        (servedVersion is! int || servedVersion < held.version)) {
      projected = {
        ...row,
        'unreadCount': held.unreadCount,
        if (held.unreadCount == 0) ...{
          'firstUnreadMessageId': null,
          'firstMentionMessageId': null,
          'hasMention': false,
        },
        'readState': {
          if (frontier is Map) ...frontier,
          'kind': 'present',
          'maxReadSeq': held.maxReadSeq.toString(),
          'readStateVersion': held.version,
        },
      };
    }
    final prior = retained?['readState'];
    final priorVersion = prior is Map ? prior['readStateVersion'] : null;
    final priorCursor = prior is Map
        ? canonicalWireSeq(prior['maxReadSeq'])
        : null;
    final priorCount = retained?['unreadCount'];
    final current = projected['readState'];
    final currentVersion = current is Map ? current['readStateVersion'] : null;
    // An optimistic local "read" also paints zero without advancing its cursor
    // version; that zero cannot serve as an accepted unread acknowledgement.
    if (retained != null &&
        activityScopeId(retained) == id &&
        prior is Map &&
        prior['kind'] == 'present' &&
        priorVersion is int &&
        priorVersion > 0 &&
        priorCursor != null &&
        priorCount is int &&
        priorCount > 0 &&
        (accepted == null || accepted['readStateVersion'] <= priorVersion) &&
        (currentVersion is! int || currentVersion < priorVersion)) {
      final priorActivity = prior['latestActivity'];
      final currentActivity = current is Map ? current['latestActivity'] : null;
      final priorLatest = priorActivity is Map
          ? canonicalUint64(priorActivity['seq'])
          : null;
      final currentLatest = currentActivity is Map
          ? canonicalUint64(currentActivity['seq'])
          : null;
      projected = {
        ...projected,
        'unreadCount': priorCount,
        for (final key in const [
          'firstUnreadMessageId',
          'firstMentionMessageId',
          'hasMention',
        ])
          if (retained.containsKey(key)) key: retained[key],
        'readState': {
          if (current is Map) ...current,
          'kind': 'present',
          'maxReadSeq': priorCursor.toString(),
          'readStateVersion': priorVersion,
          if (priorLatest != null &&
              (currentLatest == null || priorLatest > currentLatest))
            'latestActivity': priorActivity,
        },
      };
    } else if (admitInboxFrontier &&
        identical(projected, row) &&
        !holdsActivityUnread(id)) {
      projected = keepActivityUnreadOverReadBehind(row, retained, accepted);
    }
    final count = projected['unreadCount'];
    if (count is num &&
        count > 0 &&
        _pendingReadKeepsActivityRead(id, projected, accepted)) {
      return clearActivityUnreadFields(projected) ?? projected;
    }
    return projected;
  }

  /// A read-all keeps the Activity it covered read until it settles.
  bool _pendingReadKeepsActivityRead(String id, Map incoming, Map? accepted) {
    final sent = SourceReadAllTransport.pendingActivityRead(client, id);
    if (sent == null ||
        marks.contains(id) ||
        _holdsAutoRead(id) ||
        (accepted?['readStateVersion'] as int? ?? 0) > sent.version) {
      return false;
    }
    final version = switch (incoming['readState']) {
      {'readStateVersion': final int value} => value,
      _ => 0,
    };
    final latest = activityFrontier(incoming);
    return latest != null && latest <= sent.frontier && version <= sent.version;
  }

  bool _coversServedMark(String id, int version) {
    final sent = SourceReadAllTransport.pendingActivityRead(client, id);
    return sent != null && version <= sent.version;
  }

  bool _acceptServedMark(String id, Object? frontier) {
    if (frontier
        case {
          'kind': 'present',
          'readStateVersion': final int version,
          'markedUnread': true,
        }
        when _coversServedMark(id, version)) {
      return false;
    }
    return marks.acceptFrontier(id, frontier);
  }

  /// Read-write bookkeeping of this receiver (Web messageStore module state).
  final queue = ReadWriteQueue();

  /// Conversations marked unread with no count (Web markedUnreadStore).
  late final marks = MarkedUnreadFlags(
    onAcceptedMark: queue.forgetAcknowledgedRead,
  );

  /// Projects a mark admitted by the session's read-state ledger.
  bool acceptMark(
    String scopeId,
    int version,
    bool markedUnread, {
    bool notify = true,
  }) {
    if (markedUnread && _coversServedMark(scopeId, version)) return false;
    final changed = marks.accept(scopeId, version, markedUnread);
    if (changed && notify) _changed();
    return changed;
  }

  bool _clearMarkForRead(String id) {
    if (!marks.clearForRead(id)) return false;
    // A failed write must not make the pre-mark acknowledgement reusable.
    queue.forgetAcknowledgedRead(id);
    return true;
  }

  /// Web `clearAllMarkedUnreadForRead`: Mark all read is going out, so every
  /// mark is read now, not when the frames or the snapshot arrive.
  void writeGoingOut(String path) {
    if (path == '/channels/inbox/read-all') clearAllMarksForRead();
  }

  void clearAllMarksForRead() {
    for (final id in marks.marked) {
      queue.forgetAcknowledgedRead(id);
    }
    if (marks.clearAllForRead()) _changed();
  }

  final localReadState = ReadStateLedger();
  Map<String, int> unread = {};
  Set<String> mentions = {}, newFlags = {};

  /// Latest activity from snapshots and live rows, including own messages.
  final Map<String, BigInt> latestActivity = {};

  /// The activity bound for server and disk unread projections.
  /// A null entry is a count or mention with no known bound. An absent entry
  /// leaves the projection to sequenced live rows and their [latestActivity].
  Map<String, BigInt?> _servedReadActivity = {};

  /// Web channelStore `channelActivity` (channelDomain.ts
  /// `touchChannelActivity`): the last-message stamp the sidebar's recency
  /// sort reads for a conversation.
  ///
  /// Every `message:new` writes it, from the message ingress, as Web does from
  /// `applyMessageChannelActivity`. Reading a conversation's history never
  /// does, so opening one cannot move its sidebar row. The server's
  /// `lastMessageAt` on the channel row is the other half of that projection
  /// and stays there.
  final Map<String, DateTime> channelActivity = {};

  /// Existing open-time receipt counter and per-receiver timeline position.
  /// Projection reset deliberately leaves both objects intact.
  final Map<String, int> readPosts = {};
  final scrolledAway = RaftTimelineBottoms();

  /// Records a live message's [createdAt] in [channelId].
  ///
  /// Forward only: server-wide sequences are sparse within a channel, so a
  /// later frame can arrive before an earlier one, and the earlier one must
  /// not pull the row back down. A missing or unparsable stamp is ignored
  /// rather than replaced with this device's clock (Web substitutes
  /// `new Date()`; the sidebar sorts by server time only).
  void noteChannelActivity(String channelId, Object? createdAt) {
    if (createdAt is! String) return;
    final stamp = DateTime.tryParse(createdAt);
    if (stamp == null) return;
    final held = channelActivity[channelId];
    if (held == null || stamp.isAfter(held)) channelActivity[channelId] = stamp;
  }

  /// A new identity: counts, flags and the read write path start empty.
  void resetProjection() {
    releaseOpenThreadUnread();
    _idleCompanionRead = null;
    unread = {};
    mentions = {};
    newFlags = {};
    latestActivity.clear();
    _servedReadActivity.clear();
    channelActivity.clear();
    queue.reset();
    marks.reset();
  }

  /// Cached counts lack the activity that established their unread total.
  void restoreCachedUnread(Map<String, int> counts) {
    unread = counts;
    _servedReadActivity = {
      for (final entry in counts.entries)
        if (entry.value > 0) entry.key: null,
    };
  }

  void persistReadState() {
    final serverId = client.serverId, principal = client.user?.id;
    if (serverId == null || principal == null) return;
    _save('read-frontiers', '', _readState().exportFor(serverId, principal));
    _save('unread', '', Map.of(unread));
  }

  void persistUnread() {
    if (client.serverId == null || client.user == null) return;
    _save('unread', '', Map.of(unread));
  }

  void receiveUnread(Map<String, dynamic> row) {
    final id = row['channelId'];
    if (id is! String || _revokedChannels().contains(id)) return;
    final seq = canonicalWireSeq(row['seq']);
    if (seq != null && seq > (latestActivity[id] ?? BigInt.zero)) {
      latestActivity[id] = seq;
    }
    queue.forgetSuppressionIfNewer(id, seq);
    final mayRead =
        (id == _channelId() || id == _threadChannelId()) &&
        _mayMarkRead(id) &&
        !_holdsAutoRead(id);
    if (mayRead && scrolledAway.readsLiveArrival(id, _allowsIdleLiveRead())) {
      unawaited(_markRead(id));
      return;
    }
    if (row['senderType'] == 'user' && row['senderId'] == client.user?.id) {
      return;
    }
    final known = _channelRows().where((c) => c.id == id).firstOrNull;
    final counted = known == null
        ? unread.containsKey(id)
        : known.type != 'channel' || known.joined;
    if (!counted) return;
    final serverId = client.serverId, principal = client.user?.id;
    final frontier = serverId == null || principal == null
        ? null
        : _readState().state(serverId, principal, id);
    if (seq != null &&
        frontier != null &&
        BigInt.from(frontier['maxReadSeq']) >= seq) {
      return;
    }
    // THE unread rule's kind half ([personUnreadCounts]): a line the server
    // never counts for this reader must not count here either, or the sidebar
    // and the rail dot show a number no `/channels/unread` answer will
    // confirm. A line the event could not prove counts, because nothing
    // re-reads one conversation's count on arrival; the next refresh settles
    // it. The @ is the server's other rule and keeps no exclusions.
    final counts = personUnreadCounts(row, viewer: client.user?.id) ?? true;
    final mentioned = _mentionsMember(row);
    if (!counts && !mentioned) return;
    final messageId = row['id'];
    if (seq != null &&
        messageId is String &&
        mayRead &&
        !scrolledAway.away(id) &&
        (_supportsCompanionInputRead?.call(id) ?? false) &&
        !_isDiskOnly(id) &&
        (_visibleIds(id)?.contains(messageId) ?? false)) {
      _idleCompanionRead = (
        channelId: id,
        messageId: messageId,
        generation: _generation(),
        window: _windowGeneration(false),
      );
    }
    if (counts) {
      unread = {...unread, id: (unread[id] ?? 0) + 1};
      final held = queue.receipt(id);
      if (held != null && (seq == null || seq > held.maxReadSeq)) {
        queue.holdReceipt(id, held.withCount(held.unreadCount + 1));
      }
    }
    if (mentioned) mentions = {...mentions, id};
    if (seq == null) _servedReadActivity[id] = null;
    persistUnread();
    unawaited(_prefetch());
  }

  /// Trackpad panning bypasses the general window activity listener.
  /// Apply the same owning-companion and visible timeline checks as auto-read.
  void recordCompanionReadActivity(String id) {
    if (_supportsCompanionInputRead?.call(id) == true && _mayMarkRead(id)) {
      RaftUserActivity.mark();
    }
  }

  /// Web seenReadCatchUp: explicit input can read a live arrival that the
  /// same visible companion skipped while idle.
  void catchUpCompanionReadOnInput(String id) {
    final pending = _idleCompanionRead;
    if (pending == null) return;
    if (pending.channelId != id ||
        pending.generation != _generation() ||
        pending.window != _windowGeneration(false) ||
        _revokedChannels().contains(id) ||
        !(_visibleIds(id)?.contains(pending.messageId) ?? false) ||
        (unread[id] ?? 0) == 0 && !mentions.contains(id)) {
      _idleCompanionRead = null;
      return;
    }
    if (_mayMarkRead(id) && !scrolledAway.away(id) && !_holdsAutoRead(id)) {
      _idleCompanionRead = null;
      unawaited(_markRead(id));
    }
  }

  /// Source liveActivityUnread: what a live message does to its Activity row.
  /// It counts one unread unless it is the person's own, is read as it lands
  /// (the open conversation at its latest end, the same rule as
  /// [receiveUnread]), or the accepted read cursor already covers it.
  LiveUnread liveActivityUnread(Map message) {
    final id = message['channelId'], me = client.user?.id;
    final seq = canonicalWireSeq(message['seq']);
    final serverId = client.serverId;
    final cursor = id is! String || serverId == null || me == null
        ? null
        : _readState().state(serverId, me, id);
    final attended =
        me != null &&
        id is String &&
        !(message['senderType'] == 'user' && message['senderId'] == me) &&
        !((id == _channelId() || id == _threadChannelId()) &&
            _mayMarkRead(id) &&
            !_holdsAutoRead(id) &&
            scrolledAway.readsLiveArrival(id, _allowsIdleLiveRead())) &&
        !(seq != null &&
            cursor != null &&
            BigInt.from(cursor['maxReadSeq']) >= seq);
    // Only the caller's half: who sent it, whether it is read where it lands,
    // and the cursor. Which kinds count is the rule's half, applied once per
    // row by `rowUnreadCounts`, so this cannot leave a clause out.
    return LiveUnread(
      counts: attended,
      mention: attended && _mentionsMember(Map<String, dynamic>.from(message)),
      viewer: me,
    );
  }

  bool _mentionsMember(Map<String, dynamic> row) {
    final me = client.user?.id, list = row['mentions'];
    return me != null &&
        list is List &&
        list.any((m) => m is Map && m['type'] == 'user' && m['id'] == me);
  }

  void clearMention(String id) {
    if (mentions.contains(id)) mentions = {...mentions}..remove(id);
    if (newFlags.contains(id)) newFlags = {...newFlags}..remove(id);
  }

  /// Folds a read-only sync change whose Activity frontier is already proven.
  /// A sidebar whose own latest activity is unknown still needs a snapshot.
  bool applySyncFullRead(String id, int seq, int version) {
    final serverId = client.serverId, principal = client.user?.id;
    final latest = latestActivity[id], rows = _messages(id);
    final through = BigInt.from(seq);
    if (serverId == null ||
        principal == null ||
        !unread.containsKey(id) ||
        latest == null ||
        latest > through ||
        rows.isNotEmpty && RaftMessage(rows.last).seq > through ||
        marks.contains(id) ||
        _toggles.isNotEmpty ||
        queue.holdsManualUnread(id) ||
        queue.receipt(id) != null) {
      return false;
    }
    final ledger = _readState();
    final prior = ledger.state(serverId, principal, id);
    final oldVersion = prior?['readStateVersion'] as int?;
    final oldSeq = prior?['maxReadSeq'] as int?;
    if (oldVersion != null &&
        oldSeq != null &&
        (oldVersion > version ||
            oldSeq > seq ||
            oldVersion == version && oldSeq != seq)) {
      return false;
    }
    final outcome = ledger.consumeUpdate(
      {
        'serverId': serverId,
        'scopeId': id,
        'maxReadSeq': seq,
        'readStateVersion': version,
      },
      serverId: serverId,
      principalId: principal,
    );
    if (outcome == 'corrupt') return false;
    final changed = unread[id] != 0;
    if (changed) unread = {...unread, id: 0};
    clearMention(id);
    _servedReadActivity.remove(id);
    marks.accept(id, version, false);
    if (changed || outcome == 'accepted') persistReadState();
    _changed();
    return true;
  }

  void projectReadState(String id, {BigInt? acknowledgedThrough}) {
    final serverId = client.serverId, principal = client.user?.id;
    final currentCount = unread[id];
    if (serverId == null || principal == null || currentCount == null) {
      return;
    }
    final state = _readState().state(serverId, principal, id);
    if (state == null) return;
    final maxRead = BigInt.from(state['maxReadSeq']);
    final rows = _messages(id);
    var latest = latestActivity[id];
    if (rows.isNotEmpty) {
      final last = RaftMessage(rows.last).seq;
      if (latest == null || last > latest) latest = last;
    }
    int? count;
    var named = false;
    if (latest != null && maxRead >= latest) {
      count = 0;
    } else if (rows.isNotEmpty &&
        (latest == null || RaftMessage(rows.last).seq >= latest) &&
        !_isContext(id) &&
        !_hasGap(id) &&
        !(id == _channelId() && _hasNewer()) &&
        RaftMessage(rows.first).seq <= maxRead) {
      final above = rows.where(
        (row) =>
            RaftMessage(row).seq > maxRead &&
            !(row['senderType'] == 'user' && row['senderId'] == principal),
      );
      // The same rule the arrival answered to. A stored row carries the
      // provenance a history read serves (`messageReadColumns`), so a line the
      // server excludes is excluded here; one that reached the cache without
      // it counts, as on arrival.
      count = above
          .where((row) => personUnreadCounts(row, viewer: principal) ?? true)
          .length;
      // The @ is the server's other rule, answered over the same messages in
      // the same pass (Web `loadedReadStateProjection`): a mention above the
      // cursor lights it whether or not its message counts
      // (`inboxPersonalMentionSql` takes the cursor and no exclusion).
      named = above.any(_mentionsMember);
    }
    if (count == null) return;
    final servedActivity = _servedReadActivity[id];
    final lowers = count < currentCount || !named && mentions.contains(id);
    // A receipt for our own visible-window write can prove the entire known
    // tail even when the summary carried no sequence.
    final confirmedCurrentTail =
        acknowledgedThrough != null &&
        latest != null &&
        acknowledgedThrough >= latest &&
        maxRead >= latest;
    if (lowers &&
        !confirmedCurrentTail &&
        (servedActivity == null
            ? _servedReadActivity.containsKey(id)
            : maxRead < servedActivity &&
                  !rows.any(
                    (row) => canonicalWireSeq(row['seq']) == servedActivity,
                  ))) {
      // A newer loaded tail does not prove we received the activity bound to
      // the server's count. Sequence numbers are sparse within this scope.
      return;
    }
    if (confirmedCurrentTail) _servedReadActivity[id] = maxRead;
    if (currentCount != count) unread = {...unread, id: count};
    // The @ is answered whether or not the count moved: a read can pass the
    // last mention without changing a count that was already 0. A held @
    // holds the quiet new dot with it; the next snapshot replaces both.
    if (named) return;
    if (count == 0) {
      clearMention(id);
    } else if (mentions.contains(id)) {
      mentions = {...mentions}..remove(id);
    }
  }

  /// Drops receiver-local unread, mention, activity and pending read/unread
  /// queue state for a revoked channel/thread scope so refreshes cannot
  /// resurrect it.
  void clearRevokedChannel(String scope) {
    unread.remove(scope);
    clearMention(scope);
    latestActivity.remove(scope);
    _servedReadActivity.remove(scope);
    channelActivity.remove(scope);
    queue
      ..dropReceipt(scope)
      ..forgetAcknowledgedRead(scope)
      ..forgetPending(scope)
      ..forgetSuppression(scope)
      ..forgetManualUnread(scope);
  }

  /// Captures the read facts before the detail request. Its caller admits
  /// the returned row only while that channel and workspace are authoritative.
  bool Function(RaftChannel) captureChannelDetailRead(String id) {
    final ledger = _readState();
    final generationAtRequest = ledger.generation;
    final markAtRequest = marks.stateFor(id);
    final serverId = client.serverId, principal = client.user?.id;
    return (row) {
      final frontier = row.json['readState'];
      if (serverId == null ||
          principal == null ||
          row.json['serverId'] != serverId ||
          frontier is! Map) {
        return false;
      }
      final prior = ledger.state(serverId, principal, id);
      final before = ledger.generation;
      final outcome = ledger.consumeSnapshot(
        frontier,
        serverId: serverId,
        principalId: principal,
        scopeId: id,
        generationAtRequest: generationAtRequest,
      );
      final markChanged = _acceptSnapshotMark(
        id,
        frontier,
        outcome,
        prior: prior,
        generationAtRequest: generationAtRequest,
        markAtRequest: markAtRequest,
      );
      if (outcome == 'accepted') {
        final activity = frontier['latestActivity'];
        final latest = activity is Map
            ? canonicalUint64(activity['seq'])
            : null;
        if (latest != null) {
          final served = _servedReadActivity[id];
          if (served == null || latest > served) {
            _servedReadActivity[id] = latest;
          }
          if (latest > (latestActivity[id] ?? BigInt.zero)) {
            latestActivity[id] = latest;
            queue.forgetSuppressionIfNewer(id, latest);
          }
        }
        projectReadState(id);
      }
      final cursorChanged = ledger.generation != before;
      if (cursorChanged) persistReadState();
      return cursorChanged || markChanged;
    };
  }

  bool _acceptSnapshotMark(
    String id,
    Map frontier,
    String outcome, {
    required Map<String, dynamic>? prior,
    required int generationAtRequest,
    required ({int version, bool marked})? markAtRequest,
  }) {
    if (marks.stateFor(id) != markAtRequest) return false;
    // The ledger also calls an equal-version snapshot stale. Only that
    // accepted cursor can lend its version to a mark upgrade.
    final upgradesSameVersion =
        outcome == 'stale' &&
        prior != null &&
        (prior['generation'] as int) <= generationAtRequest &&
        frontier['readStateVersion'] == prior['readStateVersion'] &&
        frontier['markedUnread'] == true;
    return (outcome == 'accepted' ||
            outcome == 'cleared' ||
            upgradesSameVersion) &&
        _acceptServedMark(id, frontier);
  }

  Future<void> refreshUnread() async {
    final serverId = client.serverId, principal = client.user?.id;
    if (serverId == null || principal == null) return;
    // Source loadUnreadCounts: settle queued reads first, so a stale snapshot
    // cannot resurrect counts the member already cleared.
    await flushPendingReads();
    if (client.serverId != serverId || client.user?.id != principal) return;
    final requestGeneration = _readState().generation;
    try {
      final value = await RaftClient.runRevalidating(
        () => client.get('/channels/unread', query: {'summary': 1}),
      );
      if (client.serverId != serverId || client.user?.id != principal) return;
      final counts = value is Map ? value['channels'] ?? value : {};
      if (counts is Map) {
        final ledger = _readState();
        final revoked = _revokedChannels();
        final next = <String, int>{};
        final nextMentions = <String>{};
        final nextNew = <String>{};
        final nextServedReadActivity = <String, BigInt?>{};
        for (final e in counts.entries) {
          final id = e.key.toString(), entry = e.value;
          if (revoked.contains(id)) continue;
          if (entry is num) {
            final count = queue.isSuppressed(id) ? 0 : entry.toInt();
            next[id] = count;
            if (count > 0) nextServedReadActivity[id] = null;
            continue;
          }
          if (entry is! Map) continue;
          final frontier = entry['readState'];
          final outcome = ledger.consumeSnapshot(
            frontier,
            serverId: serverId,
            principalId: principal,
            scopeId: id,
            generationAtRequest: requestGeneration,
            // RisingWave projects this endpoint asynchronously. An absent row
            // cannot erase a newer positive HTTP/socket acknowledgement.
            authoritativeAbsence: false,
          );
          final state = ledger.state(serverId, principal, id);
          // An absent summary has no version of its own. It can clear a mark
          // only if the accepted read state did not advance during the request.
          final supersededAbsence =
              frontier is Map &&
              frontier['kind'] == 'absent' &&
              (state?['generation'] as int? ?? 0) > requestGeneration;
          if (!supersededAbsence) _acceptServedMark(id, frontier);
          final latest = frontier is Map && frontier['latestActivity'] is Map
              ? canonicalUint64(frontier['latestActivity']['seq'])
              : null;
          final servedActivity = outcome == 'corrupt'
              ? _servedReadActivity[id]
              : latest;
          if (latest != null) {
            final seen = latestActivity[id];
            if (seen == null || latest > seen) latestActivity[id] = latest;
            // Activity past the read cursor lifts the 30 s floor.
            queue.forgetSuppressionIfNewer(id, latest);
          }
          final fullyRead =
              state != null &&
              latest != null &&
              BigInt.from(state['maxReadSeq']) >= latest;
          next[id] = fullyRead
              ? 0
              : outcome == 'corrupt'
              ? (unread[id] ?? 0)
              : ((entry['unreadCount'] ?? 0) as num).toInt();
          // Source pendingUnreadReceipts: the answer to "mark as unread" holds
          // until a snapshot proves the same (or a newer) cursor version.
          final held = queue.receipt(id);
          if (held != null) {
            final caughtUp =
                frontier is Map &&
                frontier['kind'] == 'present' &&
                frontier['readStateVersion'] is int &&
                frontier['readStateVersion'] >= held.version;
            if (caughtUp ||
                state != null && state['readStateVersion'] > held.version) {
              queue.dropReceipt(id);
            }
          }
          // Source rememberLocalReadSuppression: for 30 s after a local read
          // a snapshot cannot repaint the cleared count, mention or new dot.
          if (queue.isSuppressed(id)) {
            next[id] = 0;
            continue;
          }
          final hasMention = entry['hasMention'] == true && next[id]! > 0;
          if (hasMention) nextMentions.add(id);
          if (next[id]! > 0 &&
              (outcome != 'corrupt' ||
                  hasMention ||
                  _servedReadActivity.containsKey(id))) {
            nextServedReadActivity[id] = servedActivity;
          }
          if (entry['hasNew'] == true) nextNew.add(id);
        }
        // Web loadUnreadCounts retires a superseded receipt even if the
        // summary no longer includes its now-read scope.
        for (final held in queue.receipts) {
          final accepted = ledger.state(serverId, principal, held.key);
          final version = accepted?['readStateVersion'];
          if (revoked.contains(held.key) ||
              version is int && version > held.value.version) {
            queue.dropReceipt(held.key);
            continue;
          }
          next[held.key] = held.value.unreadCount;
          if (held.value.unreadCount > 0) {
            nextServedReadActivity.putIfAbsent(held.key, () => null);
          }
        }
        unread = next;
        mentions = nextMentions;
        newFlags = nextNew;
        _servedReadActivity = nextServedReadActivity;
        persistReadState();
      }
      _changed();
      unawaited(_prefetch());
    } catch (_) {
      /* Keep accepted counts through transient failures. */
    }
  }

  void applyThreadUnread(dynamic threadChannelId, dynamic summary) {
    if (threadChannelId is! String ||
        summary is! Map ||
        !unread.containsKey(threadChannelId) ||
        threadChannelId == _threadChannelId()) {
      return;
    }
    final count = summary['unreadCount'];
    if (count is! int || count < 0 || unread[threadChannelId] == count) return;
    unread = {...unread, threadChannelId: count};
    if (count > 0) _servedReadActivity[threadChannelId] = null;
    persistUnread();
  }

  /// Windows painted from disk whose first fresh page has not arrived yet.
  /// Their tail may be stale, so they never send a read receipt (nor clear
  /// the unread count) until revalidated.

  /// Source markCurrentChannelRead / queueAutoReadSync: the cursor is queued,
  /// one POST per conversation is in flight, the receipt clears the unread,
  /// and a failure clears it locally anyway and keeps the cursor for the next
  /// refresh or reconnect (the local clear does not depend on the POST).
  Future<void> markRead(String id) async {
    if (_isDiskOnly(id) ||
        !_mayMarkRead(id) ||
        _holdsAutoRead(id) ||
        _revokedChannels().contains(id)) {
      return;
    }
    final rows = _messages(id)
        .where((m) => _visibleIds(id)?.contains(m['id']) ?? false)
        .toList();
    if (rows.isEmpty) return;
    if (_idleCompanionRead?.channelId == id) _idleCompanionRead = null;
    // An already-acknowledged read also settles the open-time receipt check.
    readPosts[id] = (readPosts[id] ?? 0) + 1;
    final identity = SourceReadAllIdentity.capture(client);
    final seq = RaftMessage(rows.last).seq;
    Future<bool> send(PendingRead read) => _sendRead(id, read);
    queue.dropReceipt(id);
    if (marks.contains(id)) {
      // A failed attempt clears the displayed mark. It must still retry
      // rather than reviving the acknowledgement that the mark undid.
      queue.forgetAcknowledgedRead(id);
    } else if (identity.current(client) && seq > BigInt.zero) {
      final acknowledged = queue.acknowledgedReadThrough(
        id,
        identity.key(id),
        accepted: _readState().state(
          identity.serverId!,
          identity.principalId!,
          id,
        ),
      );
      if (acknowledged != null && acknowledged >= seq) {
        queue
          ..rememberSuppression(id, seq)
          ..forgetPending(id, upTo: acknowledged);
        if (_clearReadIndicatorsThrough(id, acknowledged)) {
          persistUnread();
          _changed();
        }
        // An older repeat must still retry a higher read left queued.
        await queue.flush(id, send);
        return;
      }
    }
    queue.remember(
      id,
      PendingRead(
        seq: seq,
        wireSeq: rows.last['seq'],
        origin: client.origin,
        principal: client.user?.id,
        serverId: client.serverId,
        generation: _generation(),
        window: _windowGeneration(id == _threadChannelId()),
      ),
    );
    await queue.flush(id, send);
  }

  /// Web flushAllPendingReads, awaited before every unread snapshot.
  Future<void> flushPendingReads() =>
      queue.flushAll((id, read) => _sendRead(id, read));

  /// Posts one queued cursor. True: settled (taken, or no longer ours to
  /// send); false: keep it for the next refresh or reconnect.
  Future<bool> _sendRead(String id, PendingRead read) async {
    final identity = SourceReadAllIdentity.capture(client);
    bool same() =>
        !_isDisposed() &&
        identity.current(client) &&
        client.origin == read.origin &&
        client.user?.id == read.principal &&
        client.serverId == read.serverId;
    if (!same() || _revokedChannels().contains(id)) return true;
    // Source flushPendingRead: the read write going out reads the mark.
    if (_clearMarkForRead(id)) _changed();
    final dynamic receipt;
    try {
      receipt = await client.post(
        '/channels/$id/read',
        data: {'seq': read.wireSeq},
      );
    } catch (_) {
      if (!same() || queue.acceptedManualUnread(id)) return true;
      // Source: the cursor stays queued and the 30 s floor holds the clear,
      // unless newer activity already arrived past the attempted cursor.
      final latest = latestActivity[id];
      final covered = latest == null || latest <= read.seq;
      if (covered && ((unread[id] ?? 0) != 0 || mentions.contains(id))) {
        unread = {...unread, id: 0};
        clearMention(id);
        persistUnread();
        _changed();
      }
      return false;
    }
    if (!same() || _revokedChannels().contains(id)) return true;
    if (_generation() != read.generation ||
        read.window != _windowGeneration(id == _threadChannelId()) ||
        !_mayMarkRead(id)) {
      // The user left (or the window was replaced) while the receipt was in
      // flight. The server cursor still advanced: fold the accepted frontier
      // in and clear only what it covers, so Home never keeps an indicator
      // for a conversation that was read (Source clearUnread).
      // A reset ledger or a revoked scope never accepts a late receipt.
      if (_generation() == read.generation) {
        _acceptStaleReadReceipt(id, receipt, identity);
      }
      return true;
    }
    final outcome = _consumeLocalReadAck(id, receipt, identity);
    // An opening read may finish after the manual unread was accepted.
    // Only a newer server version supersedes that mark.
    if (queue.acceptedManualUnread(id)) {
      if (outcome != 'accepted') return true;
      queue.forgetManualUnread(id);
    }
    // Only clear unread/mention when this receipt covers the latest known
    // activity; newer arrivals during the in-flight POST must survive.
    final ackSeq =
        (receipt is Map ? canonicalUint64(receipt['maxReadSeq']) : null) ??
        read.seq;
    final state = client.serverId != null && client.user != null
        ? _readState().state(client.serverId!, client.user!.id, id)
        : null;
    final stateSeq = state?['maxReadSeq'];
    final effectiveMaxRead = stateSeq is int && BigInt.from(stateSeq) > ackSeq
        ? BigInt.from(stateSeq)
        : ackSeq;
    _clearReadIndicatorsThrough(id, effectiveMaxRead);
    persistReadState();
    _changed();
    return true;
  }

  bool _clearReadIndicatorsThrough(String id, BigInt seq) {
    final latest = latestActivity[id];
    if (latest != null && latest > seq) return false;
    final hadUnread = (unread[id] ?? 0) != 0;
    final hadMentionOrNew = mentions.contains(id) || newFlags.contains(id);
    if (hadUnread) unread = {...unread, id: 0};
    clearMention(id);
    _servedReadActivity[id] = seq;
    return hadUnread || hadMentionOrNew;
  }

  void _acceptStaleReadReceipt(
    String id,
    dynamic receipt,
    SourceReadAllIdentity identity,
  ) {
    final readGeneration = _readState().generation;
    final outcome = _consumeLocalReadAck(id, receipt, identity);
    final acknowledgedThrough = outcome != 'corrupt' && receipt is Map
        ? canonicalWireSeq(receipt['maxReadSeq'])
        : null;
    final before = unread[id] ?? 0;
    projectReadState(id, acknowledgedThrough: acknowledgedThrough);
    // Activity is a separate projection: its row can still be unread even
    // when this receiver's chat counter is already zero.
    if (_readState().generation != readGeneration ||
        (unread[id] ?? 0) != before) {
      persistReadState();
      _changed();
    }
    if ((unread[id] ?? 0) != 0) unawaited(reconcileUnread());
  }

  String _consumeLocalReadAck(
    String id,
    dynamic receipt,
    SourceReadAllIdentity identity, {
    bool readAll = false,
  }) {
    if (receipt is! Map || !identity.current(client)) return 'corrupt';
    final seq = receipt['maxReadSeq'] ?? (readAll ? receipt['seq'] : null);
    final version = receipt['readStateVersion'];
    final server = identity.serverId!, principal = identity.principalId!;
    final ledger = _readState();
    final outcome = ledger.consumeUpdate(
      {
        'serverId': server,
        'scopeId': id,
        'maxReadSeq': seq,
        'readStateVersion': version,
      },
      serverId: server,
      principalId: principal,
    );
    final acceptedVersion = ledger.state(
      server,
      principal,
      id,
    )?['readStateVersion'];
    final mark = marks.stateFor(id);
    if (outcome != 'corrupt' &&
        seq is int &&
        version is int &&
        version == acceptedVersion &&
        !(mark != null && mark.marked && mark.version >= version)) {
      queue.rememberAcknowledgedRead(id, identity.key(id), seq, version);
    }
    return outcome;
  }

  /// Source acceptActivityReadAllAck: an Activity row's persisted read-all
  /// receipt is a read-state fact for [scopeId]. Folding it into the ledger is
  /// what keeps a stale inbox response from re-presenting the row as unread.
  /// Returns false for an invalid receipt or a changed identity.
  bool acceptReadAllAck(
    String scopeId,
    dynamic receipt, {
    required String serverId,
    required String principalId,
  }) {
    if (client.serverId != serverId || client.user?.id != principalId) {
      return false;
    }
    final outcome = _consumeLocalReadAck(
      scopeId,
      receipt,
      SourceReadAllIdentity.capture(client),
      readAll: true,
    );
    if (outcome == 'corrupt') return false;
    final accepted = _readState().state(serverId, principalId, scopeId);
    if (outcome == 'stale' &&
        accepted != null &&
        receipt['readStateVersion'] is int &&
        accepted['readStateVersion'] > receipt['readStateVersion']) {
      return false;
    }
    // Source markRead (read-all): remember the 30 s floor from the answer's
    // seq, drop the queued cursor and the manual-unread skip, clear locally.
    queue
      ..dropReceipt(scopeId)
      ..forgetPending(scopeId)
      ..forgetManualUnread(scopeId);
    marks.clearForRead(scopeId);
    final seq = canonicalWireSeq(receipt['seq']);
    if (seq != null) queue.rememberSuppression(scopeId, seq);
    if ((unread[scopeId] ?? 0) != 0) unread = {...unread, scopeId: 0};
    clearMention(scopeId);
    _servedReadActivity.remove(scopeId);
    persistReadState();
    _changed();
    return true;
  }

  void setTimelineAtBottom(String id, bool atBottom) =>
      scrolledAway.set(id, atBottom);
}
