import 'dart:async';

import 'package:raft_client/raft_client.dart';
import 'package:raft_sync/raft_sync.dart' show mergeMessageProjection;

import 'local_message_deletes.dart';
import 'message_hidden_for_me.dart';
import 'message_history_events.dart';
import 'workspace_messages.dart';

// What deleting a message changes on this device, before and after the server
// has it (#proj-chat:#55 and #65). Web messageDeleteUndo.ts is the source:
// `applyLocally`, `restoreLocally` and what `send` does with an answer
// (:385-402). The requests, the Undo wait and which session or server an
// answer still belongs to are the caller's.

/// Delete for everyone, confirmed: the row reads as deleted by its author at
/// once, at [at] on this device's clock. Nothing is stored or sent.
void deleteForEveryoneLocally(
  WorkspaceMessages m,
  RaftMessage message,
  DateTime at,
) {
  LocalMessageDeletes.of(m.ledger).deleteForEveryone(message, at);
  m.context.changed();
}

/// Delete for me, confirmed: the row leaves its list at once, except a thread
/// root with replies, which keeps one line (Web `keepHiddenThreadRoot`).
void hideForMeLocally(WorkspaceMessages m, RaftMessage message) {
  final summary = m.summariesByChannel[message.channelId]?[message.id];
  final replies = summary is Map ? summary['replyCount'] : null;
  LocalMessageDeletes.of(m.ledger).hide(
    message.id,
    message.channelId,
    keepsReplies: replies is int && replies > 0,
  );
  m.context.changed();
}

/// Undo, or a refusal: the row is back exactly as it is stored.
void restoreLocalDelete(WorkspaceMessages m, String messageId) {
  LocalMessageDeletes.of(m.ledger).restore(messageId);
  m.context.changed();
}

/// The server deleted it for everyone: the store, the open thread's copy of
/// its root and the saved history have it now, and this device's own delete
/// ends. `deletedBy` is the author's: this client deletes only its own
/// messages, and the notice words the row from it. The server's
/// `message:updated` brings the rest.
void applyDeletedForEveryone(
  WorkspaceMessages m, {
  required String messageId,
  required String channelId,
  required DateTime deletedAt,
}) {
  final row = {
    'id': messageId,
    'channelId': channelId,
    'deletedAt': deletedAt.toUtc().toIso8601String(),
    'deletedBy': 'author',
  };
  m.ledger.ingestUpdate(row, expectedGeneration: m.ledger.generation);
  final parent = m.state.threadParent;
  if (parent != null && parent.id == messageId) {
    m.state.threadParent = RaftMessage(
      mergeMessageProjection(parent.json, row),
    );
  }
  LocalMessageDeletes.of(m.ledger).restore(messageId);
  MessageHistoryEvents.store(m, row, updateOnly: true);
  _settle(m, channelId);
}

/// The server hid it for this reader: the same change as `message:hidden`
/// from another device (batch 1's [applyMessageHiddenForMe]), and the saved
/// history follows, so a revisit before the network answers agrees.
void applyHiddenForMe(WorkspaceMessages m, HiddenForMe hidden) {
  final (:messageId, :channelId, :hiddenForMe) = hidden;
  applyMessageHiddenForMe(
    m,
    messageId: messageId,
    channelId: channelId,
    hiddenForMe: hiddenForMe,
  );
  if (hiddenForMe) {
    MessageHistoryEvents.store(
      m,
      hiddenPlaceholder(messageId, channelId),
      updateOnly: true,
    );
  } else {
    MessageHistoryEvents.forget(m, channelId, messageId);
  }
  _settle(m, channelId);
}

void _settle(WorkspaceMessages m, String channelId) {
  unawaited(
    m.saveWindow(channelId, thread: channelId == m.state.threadChannelId),
  );
  m.context.changed();
}
