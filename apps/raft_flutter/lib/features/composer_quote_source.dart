import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/quote_content.dart';

import '../data/source_time_formatter.dart' show sourceTimeNow;
import '../data/workspace_controller.dart';
import '../data/workspace_messages.dart';
import 'channel_footer_states.dart';
import 'channel_footer_widgets.dart' show threadParentTakesReplies;
import 'guest_shell.dart' show isGuest;
import 'private_route_guard.dart' show workspaceAuthority;
import 'raftbench_service_notice.dart';

/// A structured quote belongs to a writable conversation's own draft.
bool canAuthorQuotes(
  WorkspaceController workspace,
  bool thread,
  bool hideThreadParent,
) {
  if (hideThreadParent) return false;
  if (thread) {
    final identity = workspace.threadIdentity;
    final threadChannel = workspace.threadChannelId;
    final messages = workspace.messageDomain;
    final parent = messages.threadSourceChannel;
    return identity != null &&
        identity.taskId == null &&
        threadChannel != null &&
        threadChannel.isNotEmpty &&
        threadChannel != identity.parentChannelId &&
        !messages.threadResolutionLoading &&
        messages.threadResolutionError == null &&
        parent != null &&
        !parent.archived &&
        threadParentTakesReplies(parent) == true &&
        !jointChannelReadOnly(parent.json, sourceTimeNow()) &&
        workspace.can('viewChannel', resource: parent);
  }
  final channel = workspace.channel;
  if (channel == null) return false;
  if (channel.type == 'dm') {
    return !isGuest(workspace) &&
        channel.json['readOnlyReason'] == null &&
        !isRaftbenchServiceDm(workspace) &&
        channelFooterKind(workspace, sourceTimeNow()) ==
            ChannelFooterKind.composer;
  }
  return channel.joined && !const {'thread', 'task'}.contains(channel.type);
}

/// A plain selection quote cannot fall back to another conversation.
bool blocksPlainQuote(WorkspaceController workspace, bool thread) =>
    thread || workspace.channel?.type == 'dm';

/// Captures the recipient of a delayed quote action, including a new visit
/// to the same thread and a pending thread that resolves under the same draft.
Object quoteScope(
  WorkspaceController workspace,
  int binding,
  int timeline,
  bool thread,
) => (
  workspaceAuthority(workspace),
  binding,
  timeline,
  workspace.draftScope(thread: thread),
  thread ? workspace.threadChannelId : null,
);

/// Thread replies use the thread channel. Its visible parent is the sole
/// source outside that channel, as in Web's ThreadPanel.
bool canQuoteSource(
  WorkspaceController workspace,
  RaftMessage message, {
  required bool thread,
}) {
  if (workspace.client.restoredOffline ||
      raftQuoteShortId(message.id) == null ||
      message.retracted ||
      WorkspaceMessages.isPendingSend(message) ||
      message.string('messageType') == 'system' ||
      message.json['actionMetadata'] != null ||
      message.content.trim().isEmpty) {
    return false;
  }
  if (!thread) return message.channelId == workspace.channel?.id;
  if (message.channelId == workspace.threadChannelId) return true;
  final parent = workspace.presentedThreadParent;
  return parent?.id == message.id && parent?.channelId == message.channelId;
}

Iterable<RaftMessage> _threadQuoteSources(
  WorkspaceController workspace,
  Iterable<RaftMessage> replies,
) sync* {
  final threadChannel = workspace.threadChannelId;
  if (workspace.presentedThreadParent case final parent?) yield parent;
  yield* replies.where((reply) => reply.channelId == threadChannel);
}

bool currentThreadQuoteSource(
  WorkspaceController workspace,
  Iterable<RaftMessage> replies,
  RaftMessage source,
) => _threadQuoteSources(workspace, replies).any(
  (message) =>
      message.id == source.id &&
      message.channelId == source.channelId &&
      message.content == source.content &&
      canQuoteSource(workspace, message, thread: true),
);

RaftMessage? quoteSourceOf(
  WorkspaceController workspace,
  Iterable<RaftMessage> messages,
  String messageId, {
  required bool thread,
}) => findQuoteSource(
  thread ? _threadQuoteSources(workspace, messages) : messages,
  messageId,
);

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
