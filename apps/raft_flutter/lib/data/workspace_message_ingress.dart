import 'dart:async';

import 'package:raft_client/raft_client.dart';
import 'package:raft_sync/raft_sync.dart';

import 'message_gap_sync.dart';
import 'message_hidden_for_me.dart';
import 'received_message_quote.dart';
import 'task_discussion_read.dart';
import 'thread_reply_updates.dart';
import 'workspace_message_windows.dart';
import 'workspace_messages.dart';
import 'workspace_session_context.dart';

void recoverTaskDiscussion(
  WorkspaceMessages m,
  RaftEvent? event,
  bool Function() acceptsSource,
) {
  final identity = m.threadIdentity;
  final request = m.state.threadVisit;
  final id = m.state.threadChannelId;
  if (!isTaskDiscussion(m.context.receiverKey) ||
      !m.presentation.threadPresented ||
      identity == null ||
      request == null ||
      !request.current ||
      id == null) {
    return;
  }
  if (event == null || event.name == 'rooms:joined') {
    if (event != null) m.transport.client.joinChannel(id);
    if (!m.state.threadLoading && !m.messageWindows.contextHasNewer(id)) {
      // Global replay omits unfollowed task replies.
      unawaited(
        MessageGapSync.run(
          m,
          id,
          allowed: () => request.current && acceptsSource(),
        ),
      );
    }
    return;
  }
  final payload = event.payload;
  if (event.name != 'sync:resume:response' ||
      payload is! Map ||
      payload['messages'] is! List ||
      m.state.threadLoading) {
    return;
  }
  final ledger = m.ledger, windows = m.messageWindows;
  final rows = <Map<String, dynamic>>[];
  final seen = <String>{};
  for (final row in (payload['messages'] as List).whereType<Map>()) {
    final key = row['id'];
    if (row['channelId'] != id || key is! String || ledger.contains(id, key)) {
      continue;
    }
    final anchor = row['conversationContext'];
    if (anchor is Map &&
        (anchor['parentChannelId'] != null &&
                anchor['parentChannelId'] != identity.parentChannelId ||
            anchor['taskId'] != null && anchor['taskId'] != identity.taskId)) {
      continue;
    }
    if (seen.add(key)) rows.add(Map<String, dynamic>.from(row));
  }
  if (rows.isEmpty) return;
  // The session owns persistence and the replay cursor. This visit only
  // projects missing rows into its local window.
  windows.acceptRows(
    request,
    id,
    rows,
    visible: windows.contextHasNewer(id) ? const [] : null,
  );
  m.context.changed();
}

/// Live presentation facts and existing side effects for message ingress.
/// Every getter remains live; no snapshot replaces an original admission check.
abstract interface class WorkspaceMessageIngressPort {
  RaftChannel? get channel;
  String? get threadChannelId;
  bool get hasNewer;
  void confirmMessageSend(Map<String, dynamic> row);
  void storeMessage(Map<String, dynamic> row, {bool updateOnly = false});
  void overlayMessageReactions(Map<String, dynamic> row);
  void receiveMessageUnread(Map<String, dynamic> row);
  Future<void> revalidateMessageTail(String id);
  Future<void> saveMessageWindow(
    String id, {
    bool thread = false,
    bool coalesce = false,
  });
}

/// Consumes message/thread-reply socket events. Returns true only when message
/// or thread-reply state was mutated.
bool consumeWorkspaceMessageEvent(
  RaftEvent event, {
  required WorkspaceSessionContext context,
  required WorkspaceMessageIngressPort presentation,
  required WorkspaceMessages messages,
}) {
  final ledger = messages.ledger, windows = messages.messageWindows;
  // Web liveGapFill setGapFillReader: a scheduled fill reads its channel.
  LiveGapFill.of(ledger).reader ??= (id) =>
      unawaited(MessageGapSync.run(messages, id));
  if (event.name == 'thread:updated' && event.payload is Map) {
    // Web v1.24 threadLiveReplies.ts: `message:new` of a thread under a DM or
    // private parent reaches only its followers, so the open thread also
    // takes its reply from `thread:updated`; the ledger keeps it once.
    final reply = (event.payload as Map)['latestReply'];
    final id = presentation.threadChannelId;
    if (reply is Map &&
        id != null &&
        reply['channelId'] == id &&
        reply['id'] is String &&
        !context.isChannelRevoked(id) &&
        !ledger.contains(id, reply['id']) &&
        !windows.contextHasNewer(id)) {
      final row = Map<String, dynamic>.from(reply)..remove('resolvedQuotes');
      final messageId = row['id'] as String;
      presentation.storeMessage(row);
      ledger.ingest([row], expectedGeneration: ledger.generation);
      windows.reveal(liveWindowWrite, id, [messageId]);
      hydrateLiveReceivedQuote(messages, id, messageId, null);
      presentation.saveMessageWindow(id, thread: true);
      return true;
    }
    return false;
  }
  if (event.name == 'message:hidden') {
    // Delete for me, from this person's other device (Web socketBridge
    // `message:hidden`): the row leaves this device's lists, or becomes the
    // server's placeholder when its thread keeps the replies.
    final hidden = readHiddenForMe(event.payload);
    if (hidden == null) return false;
    return applyMessageHiddenForMe(
      messages,
      messageId: hidden.messageId,
      channelId: hidden.channelId,
      hiddenForMe: hidden.hiddenForMe,
    );
  }
  if (event.name == ThreadReplyUpdatedEvent.name) {
    final update = ThreadReplyUpdatedEvent.read(event.payload);
    // Merge-only: the inline preview, never the conversation's rows.
    return update != null && applyThreadReplyUpdate(messages, update.message);
  }
  if ((event.name == 'message:new' || event.name == 'message:updated') &&
      event.payload is Map) {
    final row = Map<String, dynamic>.from(event.payload)
      ..remove('resolvedQuotes');
    final channelId = row['channelId'];
    if (channelId is String && context.isChannelRevoked(channelId)) {
      return false;
    }
    presentation.confirmMessageSend(row);
    final messageId = row['id'];
    final previous = channelId is String && messageId is String
        ? ledger.message(channelId, messageId)
        : null;
    if (event.name == 'message:updated') {
      presentation.storeMessage(row, updateOnly: true);
      if (!ledger.ingestUpdate(row, expectedGeneration: ledger.generation)) {
        return false;
      }
      presentation.overlayMessageReactions(row);
      applyThreadReplyUpdate(messages, row);
    } else {
      // Server-wide sequences are sparse within a channel, and a later frame
      // may arrive before an earlier one. The ledger owns identity de-duplication.
      presentation.storeMessage(row);
      ledger.ingest([row], expectedGeneration: ledger.generation);
      // Web applyMessageChannelActivity: every delivery stamps its channel for
      // the sidebar's recency sort, a row the ledger already holds included.
      // The sender's own echo is such a row whenever the send's answer landed
      // first, and `duplicate` below withholds only the unread count.
      if (channelId is String) {
        messages.channels.reads.noteChannelActivity(
          channelId,
          row['createdAt'],
        );
      }
    }
    final id = row['channelId'];
    if (id == presentation.channel?.id && !presentation.hasNewer ||
        id == presentation.threadChannelId && !windows.contextHasNewer(id)) {
      if (event.name == 'message:new' && id == presentation.channel?.id) {
        final tailBefore = windows.newestVisibleSequence(id);
        final gapFilled = windows.fillWindowGap(
          id,
          row['id'],
          newest: tailBefore,
        );
        if (gapFilled) {
          unawaited(presentation.revalidateMessageTail(id));
        }
        // Web liveGapFill: shown at once across a seq jump; the hole behind
        // it is read in the background from the window tail.
        final tail = gapFilled ? windows.newestVisibleSequence(id) : tailBefore;
        final seq = BigInt.tryParse('${row['seq']}');
        if (tail > BigInt.zero && seq != null && seq > tail + BigInt.one) {
          LiveGapFill.of(ledger).remember(id, row['id'], tail);
        }
      }
      windows.reveal(liveWindowWrite, id, [row['id']]);
      if (event.name == 'message:new' &&
          channelId is String &&
          messageId is String) {
        hydrateLiveReceivedQuote(messages, channelId, messageId, previous);
      }
      presentation.saveMessageWindow(
        id,
        thread: id == presentation.threadChannelId,
        coalesce: event.name == 'message:updated',
      );
    } else if (event.name == 'message:new' &&
        id is String &&
        row['id'] is String &&
        windows.retainsLiveTail(id)) {
      windows.reveal(liveWindowWrite, id, [row['id']]);
    }
    // Source messageStore: counts move per event; only a first delivery
    // counts, and an edit never does.
    if (event.name == 'message:new' && previous == null) {
      presentation.receiveMessageUnread(row);
    }
    return true;
  }
  return false;
}
