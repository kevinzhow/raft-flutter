import 'dart:async';

import 'package:raft_client/raft_client.dart';
import 'package:raft_sync/raft_sync.dart';

import 'inbox_in_place_unread.dart' show LiveUnread;
import 'mark_unread_outcome.dart';
import 'marked_unread_flags.dart';
import 'read_write_queue.dart';
import 'resource_row_reconcile.dart';
import 'source_read_all_transport.dart';
import 'user_activity.dart';

class ConversationReadRepository {
  ConversationReadRepository(
    this.client, {
    required this._readState,
    required this._revokedChannels,
    required this._channelId,
    required this._threadChannelId,
    required this._mobileNavigation,
    required this._mayMarkRead,
    required this._markRead,
    required this._channelRows,
    required this._messages,
    required this._isContext,
    required this._hasNewer,
    required this._save,
    required this._changed,
    required this._prefetch,
    bool Function(String)? isDiskOnly,
    Set<String>? Function(String)? visibleIds,
    int Function()? generation,
    int Function(bool)? windowGeneration,
    bool Function()? isDisposed,
    this._refreshUnread,
  }) : _isDiskOnly = isDiskOnly ?? _noReceiptWindow,
       _visibleIds = visibleIds ?? _noVisibleIds,
       _generation = generation ?? _zeroGeneration,
       _windowGeneration = windowGeneration ?? _zeroWindowGeneration,
       _isDisposed = isDisposed ?? _notDisposed;

  final RaftClient client;
  final ReadStateLedger Function() _readState;
  final Set<String> Function() _revokedChannels;
  final String? Function() _channelId, _threadChannelId;
  final bool Function() _mobileNavigation, _hasNewer;
  final bool Function(String) _mayMarkRead, _isContext;
  final Future<void> Function(String) _markRead;
  final List<RaftChannel> Function() _channelRows;
  final List<Map<String, dynamic>> Function(String) _messages;
  final Future<void> Function(String, String, dynamic) _save;
  final void Function() _changed;
  final Future<void> Function() _prefetch;
  final bool Function(String) _isDiskOnly;
  final Set<String>? Function(String) _visibleIds;
  final int Function() _generation;
  final int Function(bool) _windowGeneration;
  final bool Function() _isDisposed;
  final Future<void> Function()? _refreshUnread;

  static bool _noReceiptWindow(String id) => true;
  static Set<String>? _noVisibleIds(String id) => null;
  static int _zeroGeneration() => 0;
  static int _zeroWindowGeneration(bool thread) => 0;
  static bool _notDisposed() => false;

  Future<void> reconcileUnread() => _refreshUnread?.call() ?? refreshUnread();

  Future<void> markAllRead(String id, {SourceReadAllIdentity? identity}) =>
      _toggle(_markAllRead(id, identity: identity));

  Future<void> _markAllRead(
    String id, {
    SourceReadAllIdentity? identity,
  }) async {
    final captured = identity ?? SourceReadAllIdentity.capture(client);
    if (_isDisposed() ||
        _revokedChannels().contains(id) ||
        !captured.current(client)) {
      return;
    }
    if (holdsOpenThreadUnread(id)) releaseOpenThreadUnread();
    if (marks.clearForRead(id)) _changed();
    final receipt = await SourceReadAllTransport.of(client)
        .readAll(id, identity: captured);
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

  Future<void> markUnread(String id) async {
    await markUnreadWithProjection(id);
  }

  String? _openThreadUnread;

  bool holdsOpenThreadUnread(String id) => _openThreadUnread == id;

  void releaseOpenThreadUnread() => _openThreadUnread = null;

  Future<void> markOpenThreadUnread(String id) async {
    if (id != _threadChannelId()) return;
    _openThreadUnread = id;
    try {
      await markUnread(id);
    } catch (_) {}
  }

  Future<bool> markUnreadWithProjection(
    String id, {
    void Function()? onNothingUnread,
  }) =>
      _toggle(_markUnreadWithProjection(id, onNothingUnread: onNothingUnread));

  final _toggles = <Future<void>>{};

  Future<T> _toggle<T>(Future<T> write) {
    final done = write.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    _toggles.add(done);
    done.whenComplete(() => _toggles.remove(done));
    return write;
  }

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
      ..forgetPending(id)
      ..forgetSuppression(id);
    if (id == _channelId()) {
      queue.rememberManualUnread(id);
    } else {
      queue.forgetManualUnread(id);
    }
    try {
      if (inFlight != null) await inFlight.catchError((_) {});
      if (!current()) return false;
      final answer = await client.post('/channels/$id/unread');
      if (!current()) return false;
      if (resolveMarkUnreadOutcome(answer) == MarkUnreadOutcome.nothing) {
        onNothingUnread?.call();
      }
      return _holdUnreadAnswer(id, answer, identity);
    } finally {
      if (current()) await reconcileUnread();
    }
  }

  bool _holdUnreadAnswer(
    String id,
    dynamic answer,
    SourceReadAllIdentity identity,
  ) {
    final count = answer is Map ? answer['unreadCount'] : null;
    final version = answer is Map ? answer['readStateVersion'] : null;
    final maxRead = answer is Map
        ? canonicalWireSeq(answer['maxReadSeq'])
        : null;
    if (count is! num || count < 0) return false;
    final outcome = resolveMarkUnreadOutcome(answer);
    if (outcome == MarkUnreadOutcome.marked && version is int && version > 0) {
      marks.accept(id, version, true);
    }
    var projected = false;
    if (version is int && version > 0 && maxRead != null) {
      final accepted = _readState().state(
        identity.serverId!,
        identity.principalId!,
        id,
      );
      if (accepted != null && accepted['readStateVersion'] > version) {
        return false;
      }
      queue.dropReceipt(id);
      _readState().consumeUpdate(
        {
          'serverId': identity.serverId,
          'scopeId': id,
          'maxReadSeq': maxRead.toInt(),
          'readStateVersion': version,
        },
        serverId: identity.serverId!,
        principalId: identity.principalId!,
      );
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
    if (id == _channelId() && outcome != MarkUnreadOutcome.nothing) {
      queue.rememberManualUnread(id);
    } else {
      queue.forgetManualUnread(id);
    }
    unread = {...unread, id: count.toInt()};
    persistReadState();
    persistUnread();
    _changed();
    return projected;
  }

  Map<String, dynamic> projectActivityReadState(
    Map<String, dynamic> row, {
    Map<String, dynamic>? retained,
  }) {
    final id = activityScopeId(row);
    final serverId = client.serverId, principal = client.user?.id;
    if (id == null || serverId == null || principal == null) return row;
    final accepted = _readState().state(serverId, principal, id);
    final held = queue.receipt(id);
    final frontier = row['readState'];
    marks.acceptFrontier(id, frontier);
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
    }
    return projected;
  }

  final queue = ReadWriteQueue();

  final marks = MarkedUnreadFlags();

  void acceptMark(String scopeId, int version, bool markedUnread) {
    if (marks.accept(scopeId, version, markedUnread)) _changed();
  }

  void writeGoingOut(String path) {
    if (path == '/channels/inbox/read-all') clearAllMarksForRead();
  }

  void clearAllMarksForRead() {
    if (marks.clearAllForRead()) _changed();
  }

  final localReadState = ReadStateLedger();
  Map<String, int> unread = {};
  Set<String> mentions = {}, newFlags = {};

  final Map<String, BigInt> latestActivity = {};

  final Map<String, int> readPosts = {};
  final scrolledAway = RaftTimelineBottoms();

  void resetProjection() {
    releaseOpenThreadUnread();
    unread = {};
    mentions = {};
    newFlags = {};
    latestActivity.clear();
    queue.reset();
    marks.reset();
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
    if ((id == _channelId() || id == _threadChannelId()) &&
        _mayMarkRead(id) &&
        !holdsOpenThreadUnread(id) &&
        scrolledAway.readsLiveArrival(id, _mobileNavigation())) {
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
    unread = {...unread, id: (unread[id] ?? 0) + 1};
    final held = queue.receipt(id);
    if (held != null && (seq == null || seq > held.maxReadSeq)) {
      queue.holdReceipt(id, held.withCount(held.unreadCount + 1));
    }
    if (_mentionsMember(row)) mentions = {...mentions, id};
    persistUnread();
    unawaited(_prefetch());
  }

  LiveUnread liveActivityUnread(Map message) {
    final id = message['channelId'], me = client.user?.id;
    final seq = canonicalWireSeq(message['seq']);
    final serverId = client.serverId;
    final cursor = id is! String || serverId == null || me == null
        ? null
        : _readState().state(serverId, me, id);
    final counts =
        me != null &&
        id is String &&
        !(message['senderType'] == 'user' && message['senderId'] == me) &&
        !((id == _channelId() || id == _threadChannelId()) &&
            _mayMarkRead(id) &&
            !holdsOpenThreadUnread(id) &&
            scrolledAway.readsLiveArrival(id, _mobileNavigation())) &&
        !(seq != null &&
            cursor != null &&
            BigInt.from(cursor['maxReadSeq']) >= seq);
    return LiveUnread(
      counts: counts,
      mention: counts && _mentionsMember(Map<String, dynamic>.from(message)),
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

  void projectReadState(String id) {
    final serverId = client.serverId, principal = client.user?.id;
    if (serverId == null || principal == null || !unread.containsKey(id)) {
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
    if (latest != null && maxRead >= latest) {
      count = 0;
    } else if (rows.isNotEmpty &&
        (latest == null || RaftMessage(rows.last).seq >= latest) &&
        !_isContext(id) &&
        !(id == _channelId() && _hasNewer()) &&
        RaftMessage(rows.first).seq <= maxRead) {
      count = rows
          .where(
            (row) =>
                RaftMessage(row).seq > maxRead &&
                !(row['senderType'] == 'user' && row['senderId'] == principal),
          )
          .length;
    }
    if (count == null || unread[id] == count) return;
    unread = {...unread, id: count};
    if (count == 0) clearMention(id);
  }

  void clearRevokedChannel(String scope) {
    unread.remove(scope);
    clearMention(scope);
    latestActivity.remove(scope);
    queue
      ..dropReceipt(scope)
      ..forgetPending(scope)
      ..forgetSuppression(scope)
      ..forgetManualUnread(scope);
  }

  Future<void> refreshUnread() async {
    final serverId = client.serverId, principal = client.user?.id;
    if (serverId == null || principal == null) return;
    await flushPendingReads();
    if (client.serverId != serverId || client.user?.id != principal) return;
    final requestGeneration = _readState().generation;
    try {
      final value = await client.get('/channels/unread', query: {'summary': 1});
      if (client.serverId != serverId || client.user?.id != principal) return;
      final counts = value is Map ? value['channels'] ?? value : {};
      if (counts is Map) {
        final revoked = _revokedChannels();
        final next = <String, int>{};
        final nextMentions = <String>{};
        final nextNew = <String>{};
        for (final e in counts.entries) {
          final id = e.key.toString(), entry = e.value;
          if (revoked.contains(id)) continue;
          if (entry is num) {
            next[id] = queue.isSuppressed(id) ? 0 : entry.toInt();
            continue;
          }
          if (entry is! Map) continue;
          final frontier = entry['readState'];
          marks.acceptFrontier(id, frontier);
          final outcome = _readState().consumeSnapshot(
            frontier,
            serverId: serverId,
            principalId: principal,
            scopeId: id,
            generationAtRequest: requestGeneration,
            authoritativeAbsence: false,
          );
          final state = _readState().state(serverId, principal, id);
          final latest = frontier is Map && frontier['latestActivity'] is Map
              ? canonicalUint64(frontier['latestActivity']['seq'])
              : null;
          if (latest != null) {
            latestActivity[id] = latest;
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
          if (queue.isSuppressed(id)) {
            next[id] = 0;
            continue;
          }
          if (entry['hasMention'] == true && next[id]! > 0) {
            nextMentions.add(id);
          }
          if (entry['hasNew'] == true) nextNew.add(id);
        }
        for (final held in queue.receipts) {
          if (revoked.contains(held.key)) {
            queue.dropReceipt(held.key);
            continue;
          }
          next[held.key] = held.value.unreadCount;
        }
        unread = next;
        mentions = nextMentions;
        newFlags = nextNew;
        persistReadState();
      }
      _changed();
      unawaited(_prefetch());
    } catch (_) {}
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
    persistUnread();
  }

  Future<void> markRead(String id) async {
    if (_isDiskOnly(id) || !_mayMarkRead(id) || holdsOpenThreadUnread(id)) {
      return;
    }
    final rows = _messages(id)
        .where((m) => _visibleIds(id)?.contains(m['id']) ?? false)
        .toList();
    if (rows.isEmpty) return;
    readPosts[id] = (readPosts[id] ?? 0) + 1;
    queue
      ..dropReceipt(id)
      ..remember(
        id,
        PendingRead(
          seq: RaftMessage(rows.last).seq,
          wireSeq: rows.last['seq'],
          origin: client.origin,
          principal: client.user?.id,
          serverId: client.serverId,
          generation: _generation(),
          window: _windowGeneration(id == _threadChannelId()),
        ),
      );
    await queue.flush(id, (read) => _sendRead(id, read));
  }

  Future<void> flushPendingReads() =>
      queue.flushAll((id, read) => _sendRead(id, read));

  Future<bool> _sendRead(String id, PendingRead read) async {
    bool same() =>
        !_isDisposed() &&
        client.origin == read.origin &&
        client.user?.id == read.principal &&
        client.serverId == read.serverId;
    if (!same() || _revokedChannels().contains(id)) return true;
    if (marks.clearForRead(id)) _changed();
    final dynamic receipt;
    try {
      receipt = await client.post(
        '/channels/$id/read',
        data: {'seq': read.wireSeq},
      );
    } catch (_) {
      if (!same()) return true;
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
    if (!same()) return true;
    if (_generation() != read.generation ||
        read.window != _windowGeneration(id == _threadChannelId()) ||
        !_mayMarkRead(id)) {
      if (_generation() == read.generation &&
          !_revokedChannels().contains(id)) {
        _acceptStaleReadReceipt(id, receipt);
      }
      return true;
    }
    if (receipt is Map && client.serverId != null && client.user != null) {
      _readState().consumeUpdate(
        {
          'serverId': client.serverId,
          'scopeId': id,
          'maxReadSeq': receipt['maxReadSeq'],
          'readStateVersion': receipt['readStateVersion'],
        },
        serverId: client.serverId!,
        principalId: client.user!.id,
      );
    }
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
    final latest = latestActivity[id];
    if (latest == null || latest <= effectiveMaxRead) {
      if ((unread[id] ?? 0) != 0) unread = {...unread, id: 0};
      clearMention(id);
    }
    persistReadState();
    _changed();
    return true;
  }

  void _acceptStaleReadReceipt(String id, dynamic receipt) {
    final serverId = client.serverId, principal = client.user?.id;
    if (_isDisposed() || serverId == null || principal == null) return;
    final readGeneration = _readState().generation;
    if (receipt is Map) {
      _readState().consumeUpdate(
        {
          'serverId': serverId,
          'scopeId': id,
          'maxReadSeq': receipt['maxReadSeq'],
          'readStateVersion': receipt['readStateVersion'],
        },
        serverId: serverId,
        principalId: principal,
      );
    }
    final before = unread[id] ?? 0;
    projectReadState(id);
    if (_readState().generation != readGeneration ||
        (unread[id] ?? 0) != before) {
      persistReadState();
      _changed();
    }
    if ((unread[id] ?? 0) != 0) unawaited(reconcileUnread());
  }

  bool acceptReadAllAck(
    String scopeId,
    dynamic receipt, {
    required String serverId,
    required String principalId,
  }) {
    if (client.serverId != serverId || client.user?.id != principalId) {
      return false;
    }
    if (receipt is! Map) return false;
    final outcome = _readState().consumeUpdate(
      {
        'serverId': serverId,
        'scopeId': scopeId,
        'maxReadSeq': receipt['maxReadSeq'] ?? receipt['seq'],
        'readStateVersion': receipt['readStateVersion'],
      },
      serverId: serverId,
      principalId: principalId,
    );
    if (outcome == 'corrupt') return false;
    final accepted = _readState().state(serverId, principalId, scopeId);
    if (outcome == 'stale' &&
        accepted != null &&
        receipt['readStateVersion'] is int &&
        accepted['readStateVersion'] > receipt['readStateVersion']) {
      return false;
    }
    queue
      ..dropReceipt(scopeId)
      ..forgetPending(scopeId)
      ..forgetManualUnread(scopeId);
    marks.clearForRead(scopeId);
    final seq = canonicalWireSeq(receipt['seq']);
    if (seq != null) queue.rememberSuppression(scopeId, seq);
    if ((unread[scopeId] ?? 0) != 0) unread = {...unread, scopeId: 0};
    clearMention(scopeId);
    persistReadState();
    _changed();
    return true;
  }

  void setTimelineAtBottom(String id, bool atBottom) =>
      scrolledAway.set(id, atBottom);
}
