import 'dart:async';

import 'package:raft_client/raft_client.dart';
import 'package:raft_sync/raft_sync.dart';

import 'message_gap_sync.dart';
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
  windows.acceptRows(
    request,
    id,
    rows,
    visible: windows.contextHasNewer(id) ? const [] : null,
  );
  m.context.changed();
}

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

bool consumeWorkspaceMessageEvent(
  RaftEvent event, {
  required WorkspaceSessionContext context,
  required WorkspaceMessageIngressPort presentation,
  required WorkspaceMessages messages,
}) {
  final ledger = messages.ledger, windows = messages.messageWindows;
  LiveGapFill.of(ledger).reader ??= (id) =>
      unawaited(MessageGapSync.run(messages, id));
  if (event.name == 'thread:updated' && event.payload is Map) {
    final reply = (event.payload as Map)['latestReply'];
    final id = presentation.threadChannelId;
    if (reply is Map &&
        id != null &&
        reply['channelId'] == id &&
        reply['id'] is String &&
        !context.isChannelRevoked(id) &&
        !ledger.contains(id, reply['id']) &&
        !windows.contextHasNewer(id)) {
      final row = Map<String, dynamic>.from(reply);
      presentation.storeMessage(row);
      ledger.ingest([row], expectedGeneration: ledger.generation);
      windows.reveal(liveWindowWrite, id, [row['id']]);
      presentation.saveMessageWindow(id, thread: true);
    }
    return true;
  }
  if (event.name == ThreadReplyUpdatedEvent.name) {
    final update = ThreadReplyUpdatedEvent.read(event.payload);
    return update != null && applyThreadReplyUpdate(messages, update.message);
  }
  if ((event.name == 'message:new' || event.name == 'message:updated') &&
      event.payload is Map) {
    final row = Map<String, dynamic>.from(event.payload);
    final channelId = row['channelId'];
    if (channelId is String && context.isChannelRevoked(channelId)) {
      return false;
    }
    presentation.confirmMessageSend(row);
    final duplicate =
        row['channelId'] is String &&
        row['id'] is String &&
        ledger.contains(row['channelId'], row['id']);
    if (event.name == 'message:updated') {
      presentation.storeMessage(row, updateOnly: true);
      if (!ledger.ingestUpdate(row, expectedGeneration: ledger.generation)) {
        return false;
      }
      presentation.overlayMessageReactions(row);
      applyThreadReplyUpdate(messages, row);
    } else {
      presentation.storeMessage(row);
      ledger.ingest([row], expectedGeneration: ledger.generation);
    }
    final id = row['channelId'];
    if (id == presentation.channel?.id && !presentation.hasNewer ||
        id == presentation.threadChannelId && !windows.contextHasNewer(id)) {
      if (event.name == 'message:new' && id == presentation.channel?.id) {
        if (windows.fillWindowGap(id, row['id'])) {
          unawaited(presentation.revalidateMessageTail(id));
        }
        final tail = windows.newestVisibleSequence(id);
        final seq = BigInt.tryParse('${row['seq']}');
        if (tail > BigInt.zero && seq != null && seq > tail + BigInt.one) {
          LiveGapFill.of(ledger).remember(id, row['id'], tail);
        }
      }
      windows.reveal(liveWindowWrite, id, [row['id']]);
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
    if (event.name == 'message:new' && !duplicate) {
      presentation.receiveMessageUnread(row);
    }
  }
  return true;
}
