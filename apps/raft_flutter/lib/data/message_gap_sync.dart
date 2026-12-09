import 'dart:async';

import 'package:raft_client/raft_client.dart';
import 'package:raft_sync/raft_sync.dart';

import 'channel_access_loss.dart';
import 'message_history.dart';
import 'message_history_pages.dart';
import 'workspace_messages.dart';

/// Source messageStore `syncGap` (Web v1.24.0-source.1): one visible scope
/// reads `GET /messages/sync` from its window tail, or lower where a live
/// row shown across a seq jump still has its hole unconfirmed
/// ([LiveGapFill]), and merges what it returns into the held window.
abstract final class MessageGapSync {
  // Each presentation has its own visible scopes. Keep its drain alive only
  // until the running pass and any coalesced request have settled.
  static final _visibleRuns = Expando<_VisibleGapRun>();

  /// Source `syncVisibleScopes`: catch up the open thread and presented
  /// channel from their visible tails. Overlapping requests leave one pass
  /// for the latest receiver generation and its highest requested horizon.
  static Future<void> visibleScopes(
    WorkspaceMessages m, {
    BigInt? through,
  }) async {
    if (m.context.disposed) return;
    final generation = m.ledger.generation;
    final running = _visibleRuns[m];
    if (running != null) {
      final pending = running.trailing;
      final previous = pending?.generation == generation
          ? pending?.through
          : null;
      running.trailing = (
        generation: generation,
        through: previous != null && (through == null || previous > through)
            ? previous
            : through,
      );
      return;
    }
    final active = _visibleRuns[m] = _VisibleGapRun();
    try {
      var request = (generation: generation, through: through);
      while (!m.context.disposed && request.generation == m.ledger.generation) {
        await _syncVisiblePass(m, request.generation, request.through);
        final next = active.trailing;
        if (next == null) break;
        active.trailing = null;
        request = next;
      }
    } finally {
      _visibleRuns[m] = null;
    }
  }

  static Future<void> _syncVisiblePass(
    WorkspaceMessages m,
    int generation,
    BigInt? through,
  ) async {
    final thread = m.state.threadChannelId, main = m.presentation.channel?.id;
    final targets = [
      if (thread != null &&
          !m.state.threadLoading &&
          !m.messageWindows.contextHasNewer(thread))
        thread,
      if (main != null &&
          main != thread &&
          !m.state.hasNewer &&
          !m.state.channelLoading &&
          m.pendingMessageContextChannelId != main)
        main,
    ];
    if (targets.isEmpty) return;
    var complete = true;
    for (final id in targets) {
      if (m.context.disposed || generation != m.ledger.generation) return;
      if (!await run(m, id)) complete = false;
    }
    final synced = m.session.gapSyncedThrough;
    if (complete &&
        through != null &&
        !m.context.disposed &&
        generation == m.ledger.generation &&
        (synced == null || synced.$1 != generation || synced.$2 < through)) {
      m.session.assignGapSyncedThrough((generation, through));
    }
  }

  static Future<bool> run(
    WorkspaceMessages m,
    String id, {
    BigInt? since,
    bool Function()? allowed,
  }) async {
    if (allowed?.call() == false) return false;
    // A channel this person was removed from: its sync is refused each time.
    if (ChannelAccessLoss.of(m.transport.client).isLost(id)) return true;
    final fill = LiveGapFill.of(m.ledger);
    final tail = m.messageWindows.newestVisibleSequence(id);
    final owed = fill.owedSince(id);
    var cursor = since ?? (owed != null && owed < tail ? owed : tail);
    if (cursor == BigInt.zero) return true;
    // One read per scope at a time: one asked for meanwhile runs after it.
    if (fill.joinInFlight(id, cursor)) return true;
    final read = fill.start(id), from = cursor, synced = <String>{};
    var outcome = GapReadOutcome.abandoned;
    final thread = id == m.state.threadChannelId;
    final owner = thread ? m.threadParentChannelId : id;
    final request = m.windowRequest(
      id,
      thread: thread,
      allowed: () =>
          (allowed?.call() ?? true) &&
          (thread
              ? m.state.threadChannelId == id &&
                    !m.messageWindows.contextHasNewer(id)
              : m.presentation.channel?.id == id && !m.state.hasNewer),
    );
    try {
      while (true) {
        final page = await MessageHistoryPages.read(
          m,
          request,
          id,
          thread: thread,
          after: cursor,
          limit: WorkspaceMessages.gapPageLimit,
          localFirst: false,
          remote: () async => {
            'messages': await m.transport.client.get(
              '/messages/sync',
              query: {
                'since_seq': '$cursor',
                'channel_id': id,
                'limit': WorkspaceMessages.gapPageLimit,
              },
            ),
          },
        );
        if (!request.current) return false;
        final remote = page is MessageHistoryPage
            ? page.remotePage ?? page
            : page;
        if (remote['messages'] is! List ||
            (remote['messages'] as List).isEmpty) {
          break;
        }
        final listed = page['messages'] is List
            ? page['messages'] as List
            : const [];
        final rows = [
          for (final row in listed.whereType<Map>())
            if (row['channelId'] == id && row['id'] is String)
              Map<String, dynamic>.from(row),
        ];
        if (rows.isEmpty) break;
        final arrived = [
          for (final row in rows)
            if (!m.ledger.contains(id, row['id'] as String)) row,
        ];
        final visible = m.messageWindows.visibleIds[id];
        final hasNewRows =
            arrived.isNotEmpty ||
            rows.any((row) => visible == null || !visible.contains(row['id']));
        synced.addAll(rows.map((row) => row['id'] as String));
        var next = cursor;
        for (final row in rows) {
          final seq = RaftMessage(row).seq;
          if (seq > next) next = seq;
        }
        if (hasNewRows) {
          m.messageWindows.acceptRows(request, id, rows);
          if (!await MessageHistoryPages.record(m, request, page)) {
            return false;
          }
          if (!request.current) return false;
          if (m.channels.mayMarkRead(id) && !m.channels.scrolledAway.away(id)) {
            unawaited(m.entries.markRead(id));
          } else {
            arrived.forEach(m.channels.receiveUnread);
          }
          unawaited(m.saveWindow(id, thread: thread));
          m.context.changed();
        }
        if (listed.length < WorkspaceMessages.gapPageLimit || next <= cursor) {
          break;
        }
        cursor = next;
      }
      fill.settle(id, from, read, synced);
      outcome = GapReadOutcome.read;
      return true;
    } on RaftApiException catch (e) {
      outcome = GapReadOutcome.failed;
      ChannelAccessLoss.of(m.transport.client).noteReadError(id, e);
      // Lost access is decided by the channel read and its revocation path.
      if (request.current &&
          owner != null &&
          (e.status == 403 || e.status == 404)) {
        unawaited(m.entries.refreshChannel(owner));
      }
      return false;
    } catch (_) {
      outcome = GapReadOutcome.failed;
      return false;
    } finally {
      // A read for a channel that is no longer on screen fills nothing: its
      // window is read again when it opens.
      if (outcome == GapReadOutcome.abandoned && !request.current) {
        fill.clear(id);
      }
      fill.finish(
        id,
        read,
        outcome,
        (since) => unawaited(run(m, id, since: since, allowed: allowed)),
      );
    }
  }
}

class _VisibleGapRun {
  ({int generation, BigInt? through})? trailing;
}
