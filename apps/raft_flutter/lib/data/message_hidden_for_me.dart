import 'package:raft_client/raft_client.dart';
import 'package:raft_sync/raft_sync.dart' show mergeMessageProjection;

import 'received_message_quote.dart' show refreshReceivedQuotesNaming;
import 'workspace_messages.dart';

// Delete for me (#proj-chat:#65, server #18123) as it lands on this device:
// `message:hidden` to the person's own devices, and a `message` delete in
// /api/sync/changes after being away. Web's messageHiddenForMe.ts is this
// module's source; this client offers no delete action of its own, so there is
// nothing optimistic to reconcile — the server's word is the only one.

/// The server's `{messageId, channelId, hidden: true}` and, for a thread root
/// that keeps its replies, `hiddenForMe: true` (Web [readHiddenForMe]).
typedef HiddenForMe = ({String messageId, String channelId, bool hiddenForMe});

/// Web `readHiddenForMe`: the event's own shape, else null. Anything short of
/// `hidden: true` with both ids is not this event.
HiddenForMe? readHiddenForMe(Object? payload) {
  if (payload is! Map || payload['hidden'] != true) return null;
  final messageId = payload['messageId'], channelId = payload['channelId'];
  if (messageId is! String ||
      messageId.isEmpty ||
      channelId is! String ||
      channelId.isEmpty) {
    return null;
  }
  return (
    messageId: messageId,
    channelId: channelId,
    hiddenForMe: payload['hiddenForMe'] == true,
  );
}

/// The server's placeholder for a row this person hid: the ids, `hiddenForMe`
/// and no words. [mergeMessageProjection] adds the place and time of the copy
/// it replaces, as `personalTimelineWireRows` does.
Map<String, dynamic> hiddenPlaceholder(String messageId, String channelId) => {
  'id': messageId,
  'channelId': channelId,
  'hiddenForMe': true,
  'content': '',
};

/// Web `applyMessageHiddenForMe`: this person hid a message, here or on
/// another device. It leaves the lists on this device, as the server's reads
/// now do, and the replies quoting it ask again (their quote reads hidden,
/// drawn as deleted). A thread root that keeps its replies ([hiddenForMe])
/// stays as the server's placeholder instead: one muted line, no words, which
/// is exactly what a reload would bring. With no [channelId] (a sync change
/// carries only the id), the conversation that holds it.
///
/// True when something was held and changed.
bool applyMessageHiddenForMe(
  WorkspaceMessages messages, {
  required String messageId,
  String? channelId,
  bool hiddenForMe = false,
}) {
  final ledger = messages.ledger;
  // The open thread's copy answers to the id alone, so it is hidden even when
  // no loaded conversation holds the row any more.
  var changed = _hideThreadParent(messages, messageId);
  final conversation = channelId != null && channelId.isNotEmpty
      ? channelId
      : _channelHolding(messages, messageId);
  if (conversation == null) return changed;
  if (messages.session.revocations.revokedChannels.contains(conversation)) {
    return changed;
  }
  // Read before the row goes: a root carries the thread whose replies may
  // quote it.
  final thread = _threadChannelOf(messages, conversation, messageId);
  if (hiddenForMe) {
    // The placeholder replaces the row outright (mergeMessageProjection keeps
    // nothing of a copy that has words, a sender or a quote of its own, and
    // the place and time of the one it replaces).
    changed =
        ledger.ingestUpdate(
          hiddenPlaceholder(messageId, conversation),
          expectedGeneration: ledger.generation,
        ) ||
        changed;
  } else if (ledger.message(conversation, messageId) != null) {
    ledger.remove(conversation, messageId);
    messages.visibleIds[conversation]?.remove(messageId);
    changed = true;
  }
  refreshReceivedQuotesNaming(
    messages,
    conversation,
    messageId,
    threadChannelId: thread,
  );
  return changed;
}

/// The open thread keeps its own copy of its root, which no ledger write
/// reaches. Web has one store for both, so its panel draws the muted line as
/// soon as the hide lands (`useShownHiddenForMe`); here the copy becomes the
/// same placeholder. A panel is a direct reader, not a list that can leave the
/// row out, so this holds for a plain hide too.
bool _hideThreadParent(WorkspaceMessages messages, String messageId) {
  final parent = messages.state.threadParent;
  if (parent == null || parent.id != messageId || parent.hiddenForMe) {
    return false;
  }
  messages.state.threadParent = RaftMessage(
    mergeMessageProjection(
      parent.json,
      hiddenPlaceholder(messageId, parent.channelId),
    ),
  );
  return true;
}

/// Web `channelHolding`: the loaded conversation whose rows include it.
String? _channelHolding(WorkspaceMessages messages, String messageId) {
  for (final channelId in messages.ledger.channelIds) {
    if (messages.ledger.message(channelId, messageId) != null) return channelId;
  }
  return null;
}

/// The row's own thread channel, for a root whose replies may quote it (Web
/// `refreshQuotesNaming`'s `root?.threadId`).
String? _threadChannelOf(
  WorkspaceMessages messages,
  String channelId,
  String messageId,
) {
  final row = messages.ledger.message(channelId, messageId);
  final own = row == null ? null : RaftMessage(row).threadId;
  if (own != null && own.isNotEmpty) return own;
  final summary = messages.summariesByChannel[channelId]?[messageId];
  final thread = summary is Map ? summary['threadChannelId'] : null;
  return thread is String && thread.isNotEmpty ? thread : null;
}
