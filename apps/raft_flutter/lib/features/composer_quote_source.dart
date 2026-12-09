import 'package:flutter/foundation.dart' show ValueChanged;
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/quote_content.dart';
import 'package:raft_ui/raft_ui.dart' show RaftComposerHandle;

import '../data/source_time_formatter.dart' show sourceTimeNow;
import '../data/workspace_controller.dart';
import '../data/workspace_messages.dart';
import 'channel_footer_states.dart';
import 'channel_footer_widgets.dart' show threadParentTakesReplies;
import 'chat_navigation.dart';
import 'guest_shell.dart' show guestDisallowedChannel, isGuest;
import 'private_route_guard.dart' show workspaceAuthority;
import 'raftbench_service_notice.dart';

/// A structured quote belongs to a writable conversation's own draft.
bool canAuthorQuotes(
  WorkspaceController workspace,
  bool thread,
  bool taskHeader,
  ChatNavigation? navigation,
) {
  if (thread) {
    final identity = workspace.threadIdentity;
    final threadChannel = workspace.threadChannelId;
    final messages = workspace.messageDomain;
    final parent = messages.threadSourceChannel;
    return identity != null &&
        (identity.taskId != null) == taskHeader &&
        threadChannel != null &&
        threadChannel.isNotEmpty &&
        threadChannel != identity.parentChannelId &&
        !messages.threadResolutionLoading &&
        messages.threadResolutionError == null &&
        parent != null &&
        !parent.archived &&
        _channelAcceptsQuotes(workspace, parent) &&
        !(isGuest(workspace) && guestDisallowedChannel(parent)) &&
        threadParentTakesReplies(parent) == true &&
        !externalFreezeActive(parent.json, sourceTimeNow()) &&
        workspace.can('viewChannel', resource: parent) &&
        (!taskHeader ||
            !workspace.conversationPaused &&
                navigation?.canQuoteTaskReply == true);
  }
  final channel = workspace.channel;
  return channel != null &&
      _mainComposerAcceptsQuotes(workspace, channel) &&
      (channel.type == 'dm' ||
          channel.joined && !const {'thread', 'task'}.contains(channel.type));
}

bool _channelAcceptsQuotes(
  WorkspaceController workspace,
  RaftChannel channel,
) =>
    channel.json['deletedAt'] == null &&
    channel.json['readOnlyReason'] == null &&
    (channel.type != 'dm' ||
        !isGuest(workspace) &&
            !isRaftbenchServiceDm(workspace, channel: channel));

bool _mainComposerAcceptsQuotes(
  WorkspaceController workspace,
  RaftChannel channel,
) =>
    _channelAcceptsQuotes(workspace, channel) &&
    !workspace.conversationPaused &&
    channelFooterKind(workspace, sourceTimeNow()) == ChannelFooterKind.composer;

/// The plain selection shortcut is only available in a writable main composer.
bool canAuthorPlainSelection(WorkspaceController workspace, bool thread) {
  final channel = workspace.channel;
  return !thread &&
      channel != null &&
      channel.type != 'dm' &&
      !workspace.client.restoredOffline &&
      _mainComposerAcceptsQuotes(workspace, channel);
}

bool canQuoteSelectedText(
  WorkspaceController workspace,
  RaftMessage message,
  bool thread,
  bool structured,
) => structured
    ? _canQuoteSelectionSource(workspace, message, thread: thread)
    : canAuthorPlainSelection(workspace, thread);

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

ValueChanged<String> bindSelectionQuote(
  RaftMessage source,
  RaftComposerHandle composer, {
  required Object? Function() owner,
  required bool Function() allowed,
  required bool Function() structured,
}) {
  final capturedOwner = owner();
  return (selected) {
    if (capturedOwner == null || capturedOwner != owner() || !allowed()) return;
    if (structured() && raftQuoteShortId(source.id) != null) {
      composer.quoteMessage(RaftQuoteReference(source.id, selected));
    } else {
      composer.quoteSelection(selected);
    }
  };
}

/// Thread replies use the thread channel. Only the ordinary ThreadPanel
/// exposes a parent message from another channel.
bool canQuoteSource(
  WorkspaceController workspace,
  RaftMessage message, {
  required bool thread,
}) =>
    raftQuoteShortId(message.id) != null &&
    _canQuoteSelectionSource(workspace, message, thread: thread);

bool _canQuoteSelectionSource(
  WorkspaceController workspace,
  RaftMessage message, {
  required bool thread,
}) {
  if (workspace.client.restoredOffline ||
      message.id.isEmpty ||
      message.id.startsWith('optimistic-') ||
      message.retracted ||
      WorkspaceMessages.isPendingSend(message) ||
      message.string('messageType') == 'system' ||
      message.json['actionMetadata'] != null ||
      message.content.trim().isEmpty) {
    return false;
  }
  if (!thread) return message.channelId == workspace.channel?.id;
  if (message.channelId == workspace.threadChannelId) return true;
  final parent = _threadQuoteParent(workspace);
  return parent?.id == message.id && parent?.channelId == message.channelId;
}

RaftMessage? _threadQuoteParent(WorkspaceController workspace) =>
    workspace.threadIdentity?.taskId == null
    ? workspace.presentedThreadParent
    : null;

Iterable<RaftMessage> _threadQuoteSources(
  WorkspaceController workspace,
  Iterable<RaftMessage> replies,
) sync* {
  final threadChannel = workspace.threadChannelId;
  if (_threadQuoteParent(workspace) case final parent?) yield parent;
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
      _canQuoteSelectionSource(workspace, message, thread: true),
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
