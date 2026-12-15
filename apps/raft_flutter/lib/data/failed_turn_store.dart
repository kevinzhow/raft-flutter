import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';

// Failed-turn notices (Web v1.63 components/message/
// conversationFailedTurnState.ts, #proj-runtime:#139): per conversation (a
// channel, or one thread under it), the newest notice of each agent whose
// turn there failed. A conversation's notices are read when something starts
// showing it and again on every reconnect, and kept live by
// `agent:turn_failed` / `agent:turn_failed_cleared`. A push newer than a read
// that was already under way wins over that read. A quota notice goes by
// itself when its reset comes (unless the server will resume the turn then),
// and the conversation is read again.
//
// Nothing here reads the feature flag: the line asks for a conversation only
// while `failed_turn_notice` is on, and with nobody watching the store reads
// nothing and listens to nothing.

/// Web `QUOTA_TICK_MS`: a quota countdown refreshes at least this often.
const _quotaTick = Duration(minutes: 1);

typedef FailedTurnConversation = ({String channelId, String? parentMessageId});

/// One held notice and when it arrived here (for the line's clock).
@immutable
class HeldFailedTurn {
  const HeldFailedTurn(this.notice, this.receivedAt);
  final FailedTurnNotice notice;
  final DateTime receivedAt;
}

/// The store for one client's notices. A plain [Listenable]: it lives as long
/// as its client and holds nothing while no conversation is watched.
class FailedTurnStore implements Listenable {
  FailedTurnStore({
    required this.events,
    required this.readNotices,
    required this.readDetail,
    required this.sendRetry,
    this.whenWorkspaceEnds,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  /// Runs a callback once as the client's workspace ends (a server switch, a
  /// sign-in or sign-out): what was held belongs to the old one.
  final void Function() Function(void Function())? whenWorkspaceEnds;

  final Stream<RaftEvent> events;

  /// GET a conversation's notices, a manager's detail, POST a Retry.
  final Future<List<FailedTurnNotice>> Function(FailedTurnConversation)
  readNotices;
  final Future<String?> Function(String agentId, String turnId) readDetail;
  final Future<void> Function(FailedTurnNotice) sendRetry;
  final DateTime Function() _now;

  static final _stores = Expando<FailedTurnStore>('failed turns');

  /// The store for [client] (one per client).
  static FailedTurnStore of(RaftClient client) =>
      _stores[client] ??= FailedTurnStore(
        events: client.events,
        readNotices: (c) =>
            client.failedTurns(c.channelId, parentMessageId: c.parentMessageId),
        readDetail: client.failedTurnDetail,
        sendRetry: client.retryFailedTurn,
        whenWorkspaceEnds: client.whenWorkspaceEnds,
      );

  final _listeners = <VoidCallback>[];
  final _watchers = <FailedTurnConversation, int>{};
  final _held = <FailedTurnConversation, Map<String, HeldFailedTurn>>{};

  /// Per conversation and agent: the last live push (appear, change, clear).
  final _pushedAt = <FailedTurnConversation, Map<String, DateTime>>{};
  final _retrying = <String>{};

  /// Managers' diagnostic text by turn (null: none or not readable).
  final _details = <String, String?>{};
  bool _autoResume = false;

  /// Per conversation, the latest read started: an older read that answers
  /// later, or one from before an unwatch, is dropped.
  final _epochs = <FailedTurnConversation, int>{};
  int _epoch = 0;
  int _workspace = 0;
  void Function()? _stopWorkspaceEnd;
  StreamSubscription<RaftEvent>? _subscription;
  Timer? _quotaTimer;

  @override
  void addListener(VoidCallback listener) => _listeners.add(listener);

  @override
  void removeListener(VoidCallback listener) => _listeners.remove(listener);

  void _changed() {
    _scheduleQuota();
    for (final listener in List.of(_listeners)) {
      listener();
    }
  }

  /// Whether the server resumes a quota-blocked turn itself at the reset
  /// (`quota_reset_auto_resume_v0`): such a notice stays past its reset.
  set autoResume(bool value) {
    if (value == _autoResume) return;
    _autoResume = value;
    // A read made under the other setting may have dropped (or kept) quota
    // notices: read what is watched again.
    for (final conversation in _watchers.keys.toList()) {
      unawaited(refresh(conversation));
    }
    _changed();
  }

  bool _expiresLocally(FailedTurnNotice notice, DateTime now) =>
      !(_autoResume && notice.quotaAutoResumeEligible) &&
      notice.quotaResetElapsed(now);

  /// Starts showing [conversation]: it is read now and on every reconnect,
  /// and kept live, until the returned function is called (by every watcher).
  VoidCallback watch(FailedTurnConversation conversation) {
    _watchers[conversation] = (_watchers[conversation] ?? 0) + 1;
    _subscription ??= events.listen(receive);
    _listenForWorkspaceEnd();
    unawaited(refresh(conversation));
    var done = false;
    return () {
      if (done) return;
      done = true;
      final left = (_watchers[conversation] ?? 1) - 1;
      if (left > 0) {
        _watchers[conversation] = left;
        return;
      }
      _watchers.remove(conversation);
      _held.remove(conversation);
      _pushedAt.remove(conversation);
      _epochs.remove(conversation);
      if (_watchers.isEmpty) {
        unawaited(_subscription?.cancel());
        _subscription = null;
        _stopWorkspaceEnd?.call();
        _stopWorkspaceEnd = null;
        _quotaTimer?.cancel();
        _quotaTimer = null;
        _retrying.clear();
        _details.clear();
      }
      _changed();
    };
  }

  /// Web `refreshConversationFailedTurns`: reads [conversation]'s notices and
  /// replaces what is held, except agents pushed since the read started. A
  /// failed read holds nothing (a 404 is the flag off or a conversation the
  /// viewer can't read): never a notice made up.
  Future<void> refresh(FailedTurnConversation conversation) async {
    if (!_watchers.containsKey(conversation)) return;
    final epoch = _epochs[conversation] = ++_epoch;
    final started = _now();
    List<FailedTurnNotice> notices;
    try {
      notices = await readNotices(conversation);
    } on Object {
      notices = const [];
    }
    if (_epochs[conversation] != epoch) return;
    final now = _now();
    final pushed = _pushedAt[conversation] ?? const <String, DateTime>{};
    bool pushedSince(String agentId) =>
        !(pushed[agentId]?.isBefore(started) ?? true);
    final next = <String, HeldFailedTurn>{};
    for (final notice in notices) {
      if (pushedSince(notice.agentId) || _expiresLocally(notice, now)) {
        continue;
      }
      final held = next[notice.agentId]?.notice;
      if (held == null || _newer(notice, held)) {
        next[notice.agentId] = HeldFailedTurn(notice, now);
      }
    }
    for (final MapEntry(key: agentId, value: held)
        in (_held[conversation] ?? const <String, HeldFailedTurn>{}).entries) {
      if (pushedSince(agentId) && !_expiresLocally(held.notice, now)) {
        next[agentId] = held;
      }
    }
    _held[conversation] = next;
    for (final notice in notices) {
      if (notice.canManage) unawaited(_loadDetail(notice));
    }
    _changed();
  }

  static bool _newer(FailedTurnNotice candidate, FailedTurnNotice held) =>
      candidate.turnId == held.turnId ||
      !candidate.createdAt.isBefore(held.createdAt);

  /// Handles one realtime event.
  void receive(RaftEvent event) {
    switch (event.name) {
      case agentTurnFailedEvent:
        if (FailedTurnNotice.read(event.payload) case final notice?) {
          applyNotice(notice);
        }
      case agentTurnFailedClearedEvent:
        if (FailedTurnCleared.read(event.payload) case final cleared?) {
          applyCleared(cleared);
        }
      case 'connected':
        // A reconnect may have missed pushes: read every watched one again.
        for (final conversation in _watchers.keys.toList()) {
          unawaited(refresh(conversation));
        }
    }
  }

  void applyNotice(FailedTurnNotice notice) {
    final conversation = (
      channelId: notice.channelId,
      parentMessageId: notice.parentMessageId,
    );
    if (!_watchers.containsKey(conversation)) return;
    final now = _now();
    if (_expiresLocally(notice, now)) return;
    final held = _held[conversation]?[notice.agentId]?.notice;
    if (held != null && !_newer(notice, held)) return;
    (_held[conversation] ??= {})[notice.agentId] = HeldFailedTurn(notice, now);
    (_pushedAt[conversation] ??= {})[notice.agentId] = now;
    if (notice.canManage) unawaited(_loadDetail(notice));
    _changed();
  }

  void applyCleared(FailedTurnCleared cleared) {
    final conversation = (
      channelId: cleared.channelId,
      parentMessageId: cleared.parentMessageId,
    );
    if (!_watchers.containsKey(conversation)) return;
    (_pushedAt[conversation] ??= {})[cleared.agentId] = _now();
    final agents = _held[conversation];
    if (agents?[cleared.agentId]?.notice.turnId != cleared.turnId) return;
    agents!.remove(cleared.agentId);
    _retrying.remove(cleared.turnId);
    _changed();
  }

  /// The notices of [conversation], oldest first (Web sorts by when they
  /// were made, then by agent).
  List<HeldFailedTurn> notices(FailedTurnConversation conversation) {
    final now = _now();
    return [
      for (final held
          in (_held[conversation] ?? const <String, HeldFailedTurn>{}).values)
        if (!_expiresLocally(held.notice, now)) held,
    ]..sort((a, b) {
      final byTime = a.notice.createdAt.compareTo(b.notice.createdAt);
      return byTime != 0
          ? byTime
          : a.notice.agentId.compareTo(b.notice.agentId);
    });
  }

  /// A Retry press for [turnId] is on its way.
  bool isRetrying(String turnId) => _retrying.contains(turnId);

  /// A manager's diagnostic text for [turnId], once read.
  String? detail(String turnId) => _details[turnId];

  Future<void> _loadDetail(FailedTurnNotice notice) async {
    if (_details.containsKey(notice.turnId)) return;
    _details[notice.turnId] = null;
    final workspace = _workspace;
    String? text;
    try {
      text = await readDetail(notice.agentId, notice.turnId);
    } on Object {
      return;
    }
    if (text == null || _watchers.isEmpty || workspace != _workspace) return;
    _details[notice.turnId] = text;
    _changed();
  }

  /// Web `retryConversationFailedTurn`: one press at a time per turn. Taken,
  /// the notice goes (the server clears it too); refused, it stays and the
  /// refusal comes back for the line to word, and one whose blocker or
  /// rights changed is read again.
  Future<FailedTurnRetryRefusal?> retry(FailedTurnNotice notice) async {
    if (!_retrying.add(notice.turnId)) return null;
    _changed();
    try {
      await sendRetry(notice);
      applyCleared(
        FailedTurnCleared(
          agentId: notice.agentId,
          turnId: notice.turnId,
          channelId: notice.channelId,
          parentMessageId: notice.parentMessageId,
          reason: 'retrying',
        ),
      );
      return null;
    } on FailedTurnRetryException catch (error) {
      if (error.refusal == FailedTurnRetryRefusal.changed) {
        unawaited(
          refresh((
            channelId: notice.channelId,
            parentMessageId: notice.parentMessageId,
          )),
        );
      }
      return error.refusal;
    } on RaftApiException catch (error) {
      if (error.staleScope) return null;
      return FailedTurnRetryRefusal.failed;
    } finally {
      if (_retrying.remove(notice.turnId)) _changed();
    }
  }

  /// Web's quota countdown: wakes at the earliest coming reset (at least once
  /// a minute while one is coming, for the countdown), drops what expired and
  /// reads those conversations again.
  void _scheduleQuota() {
    _quotaTimer?.cancel();
    _quotaTimer = null;
    final now = _now();
    DateTime? earliest;
    for (final agents in _held.values) {
      for (final held in agents.values) {
        final reset = held.notice.resetsAt;
        if (held.notice.failureClass != FailedTurnClass.quotaExhausted ||
            reset == null ||
            !reset.isAfter(now)) {
          continue;
        }
        if (earliest == null || reset.isBefore(earliest)) earliest = reset;
      }
    }
    if (earliest == null) return;
    final wait = Duration(
      milliseconds: math.max(
        50,
        math.min(
          _quotaTick.inMilliseconds,
          earliest.difference(now).inMilliseconds + 50,
        ),
      ),
    );
    final due = earliest;
    _quotaTimer = Timer(wait, () {
      _quotaTimer = null;
      final at = _now();
      if (!at.isBefore(due)) {
        // Web: at a reset the conversation is read again, also when the
        // notice stays (auto-resume): the server may now offer Retry.
        for (final MapEntry(key: conversation, value: agents)
            in _held.entries.toList()) {
          final reset = agents.values.where(
            (held) =>
                held.notice.failureClass == FailedTurnClass.quotaExhausted &&
                held.notice.resetsAt != null &&
                !at.isBefore(held.notice.resetsAt!),
          );
          if (reset.isEmpty) continue;
          agents.removeWhere((_, held) => _expiresLocally(held.notice, at));
          unawaited(refresh(conversation));
        }
      }
      _changed();
    });
  }

  void _listenForWorkspaceEnd() {
    final register = whenWorkspaceEnds;
    if (register == null || _stopWorkspaceEnd != null) return;
    _stopWorkspaceEnd = register(() {
      _stopWorkspaceEnd = null;
      _clearWorkspace();
      if (_watchers.isNotEmpty) _listenForWorkspaceEnd();
    });
  }

  /// The workspace ended: nothing held, pushed, pending or read carries over
  /// (a manager's detail of the old server least of all); reads under way
  /// are dropped.
  void _clearWorkspace() {
    _workspace++;
    _held.clear();
    _pushedAt.clear();
    _retrying.clear();
    _details.clear();
    _epochs.clear();
    _changed();
  }

  /// Stops listening (tests; a client's store is never disposed).
  void dispose() {
    unawaited(_subscription?.cancel());
    _subscription = null;
    _stopWorkspaceEnd?.call();
    _stopWorkspaceEnd = null;
    _quotaTimer?.cancel();
    _quotaTimer = null;
    // Reads and detail answers still under way are dropped.
    _workspace++;
    _listeners.clear();
    _watchers.clear();
    _held.clear();
    _pushedAt.clear();
    _epochs.clear();
    _retrying.clear();
    _details.clear();
  }
}
