import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/quote_content.dart';

import '../data/source_time_formatter.dart';
import '../data/workspace_controller.dart';
import '../data/workspace_messages.dart';
import 'channel_footer_states.dart';
import 'guest_shell.dart' show isGuest;
import 'raftbench_service_notice.dart';

/// The main conversation owns the quote draft for its channel or DM.
bool supportsQuoteAuthoring(
  WorkspaceController workspace, {
  required bool thread,
}) {
  final channel = workspace.channel;
  if (thread || channel == null) return false;
  if (channel.type == 'dm') {
    return !isGuest(workspace) &&
        channel.json['readOnlyReason'] == null &&
        !isRaftbenchServiceDm(workspace) &&
        channelFooterKind(workspace, sourceTimeNow()) ==
            ChannelFooterKind.composer;
  }
  return channel.joined && !const {'thread', 'task'}.contains(channel.type);
}

/// A quote uses a message in the same storage conversation as the composer.
bool canQuoteSource(WorkspaceController workspace, RaftMessage message) =>
    !workspace.client.restoredOffline &&
    raftQuoteShortId(message.id) != null &&
    message.channelId == workspace.channel?.id &&
    !message.retracted &&
    !WorkspaceMessages.isPendingSend(message) &&
    message.string('messageType') != 'system' &&
    message.json['actionMetadata'] == null &&
    message.content.trim().isNotEmpty;

/// Drafts store an eight-character ID. A colliding prefix has no unique author.
RaftMessage? findQuoteSource(Iterable<RaftMessage> messages, String messageId) {
  final shortId = raftQuoteShortId(messageId);
  if (shortId == null) return null;
  final matches = messages
      .where((message) => raftQuoteShortId(message.id) == shortId)
      .take(2)
      .toList();
  return matches.length == 1 ? matches.single : null;
}
