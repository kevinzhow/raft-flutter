import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/quote_content.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/source_time_formatter.dart' show sourceTimeNow;
import '../data/workspace_controller.dart';
import 'agent_context_view_store.dart';
import 'agent_lounge.dart' show isLoungeChannel, loungeTitle;
import 'external_sender.dart';
import 'forward_messages_dialog.dart';
import 'guest_shell.dart' show isGuest;
import 'message_delete_dialog.dart';
import 'message_edit_session.dart';
import 'message_inline_editor.dart';
import 'message_mutation.dart';
import 'message_select_text_sheet.dart';

/// The message menu entries that act beyond the row itself (Web v1.24
/// MessageItem.tsx:2866-2876 Forward, 3782-3842 Mark as Unread and Select
/// Text; messageMenuMarkUnread.ts, threadUnreadHold.ts). A null id or a false
/// flag leaves its entry out of the menu.
class MessageMenuTargets {
  const MessageMenuTargets._({
    required this.threadChannelId,
    required this.markThread,
    required this.markConversation,
    required this.dm,
    required this.forward,
    required this.selectText,
    required this.viewContext,
    required this.delete,
    required this.edit,
  });

  /// [threadPanel]: the row is in a thread panel (its parent or a reply).
  /// [active]: the conversation is the one presented (the toolbar's gate).
  factory MessageMenuTargets.of(
    BuildContext context,
    WorkspaceController w,
    RaftMessage message, {
    required bool threadPanel,
    required bool parentTile,
    required Object? summary,
    required bool active,
  }) {
    final followed = w.services.followedThreads;
    final own =
        followed.threadChannelIdFor(message.id) ??
        (summary is Map ? summary['threadChannelId'] : null) ??
        message.json['threadChannelId'] ??
        (parentTile ? w.threadChannelId : null);
    final parent = w.messageDomain.state.threadParent?.id;
    final channel = w.channel;
    final hostChannel = _hostChannelFor(w, channel);
    final viewContext = _viewContextTarget(
      context,
      w,
      message,
      channel: channel,
      hostChannel: hostChannel,
      threadPanel: threadPanel,
    );
    // Neither while this message is edited: its box ends that edit.
    final now = sourceTimeNow(), edited = MessageEditSession.of(w).open;
    final delete = edited?.messageId == message.id
        ? null
        : messageDeleteOffer(w, message, active: active, now: now);
    final composer = w.draftScope(thread: threadPanel);
    return MessageMenuTargets._(
      threadChannelId: own is String ? own : null,
      // In a thread panel every row offers the thread's own Mark as Unread
      // (useEnclosingThreadMarkUnread); in a list, a row whose thread the
      // person follows. Both only for a followed thread.
      markThread: threadPanel
          ? (parent != null && followed.isFollowing(parent)
                ? w.threadChannelId
                : null)
          : (followed.isFollowing(message.id) && own is String ? own : null),
      // The sidebar row's Mark as Unread, from a channel's or DM's list; not
      // in a channel the person has not joined (the sidebar has no row).
      markConversation:
          threadPanel || channel == null || channel.json['joined'] == false
          ? null
          : channel.id,
      dm: channel?.type == 'dm',
      forward: active && !isGuest(w) && messageForwardable(message),
      selectText:
          RaftInteraction.of(context).touch &&
          message.string('messageType') != 'system' &&
          message.content.trim().isNotEmpty,
      viewContext: viewContext,
      delete: delete,
      // In place on a desktop; the phone's edit is not offered yet.
      edit:
          delete == MessageDeleteScope.everyone &&
              MediaQuery.sizeOf(context).width >=
                  RaftLayoutMetrics.desktopBreakpoint &&
              canEditMessage(message, w.client.user?.id, now)
          ? composer
          : null,
    );
  }

  static RaftChannel? _hostChannelFor(
    WorkspaceController w,
    RaftChannel? channel,
  ) {
    if (channel == null || channel.type != 'thread') return channel;
    final parentChannelId = channel.string('parentChannelId');
    if (parentChannelId.isEmpty) return channel;
    return [
          ...w.channels,
          ...w.dms,
        ].where((c) => c.id == parentChannelId).firstOrNull ??
        channel;
  }

  static bool _isJointChannel(RaftChannel? channel) {
    if (channel == null) return false;
    if (channel.type == 'joint') return true;
    if (channel.json['isJoint'] == true) return true;
    final jointServerId = channel.json['jointServerId'];
    return jointServerId is String && jointServerId.isNotEmpty;
  }

  static OpenAgentContextView? _viewContextTarget(
    BuildContext context,
    WorkspaceController w,
    RaftMessage message, {
    required RaftChannel? channel,
    required RaftChannel? hostChannel,
    required bool threadPanel,
  }) {
    if (message.string('senderType') != 'agent' ||
        message.senderId.isEmpty ||
        channel == null ||
        _isJointChannel(hostChannel)) {
      return null;
    }
    final targetHost = hostChannel ?? channel;
    final hostChannelId =
        targetHost.type == 'thread' &&
            targetHost.string('parentChannelId').isNotEmpty
        ? targetHost.string('parentChannelId')
        : targetHost.id;
    final conversationId = threadPanel
        ? (w.threadChannelId ?? channel.id)
        : channel.id;
    final lounge = isLoungeChannel(targetHost);
    final String? channelLabel;
    if (lounge) {
      channelLabel = loungeTitle(context, w, targetHost);
    } else if (targetHost.type == 'dm' || targetHost.name.isEmpty) {
      channelLabel = null;
    } else {
      channelLabel = targetHost.name;
    }
    final agentRow = w.services.entityDirectory.agent(message.senderId);
    final agentAvatarUrl =
        (agentRow?['avatarUrl'] as String?) ??
        (message.json['senderAvatarUrl'] as String?);
    return OpenAgentContextView(
      agentId: message.senderId,
      messageId: message.id,
      agentName: message.author,
      agentAvatarUrl: agentAvatarUrl,
      content: message.content,
      createdAt: message.string('createdAt'),
      conversationId: conversationId,
      hostChannelId: hostChannelId,
      channelLabel: channelLabel,
      isLounge: lounge,
    );
  }

  /// The message's thread channel (Unfollow's target), when known.
  final String? threadChannelId;
  final String? markThread, markConversation;
  final bool dm, forward, selectText;

  /// Non-null when this agent message is eligible for Agent Context View.
  final OpenAgentContextView? viewContext;

  /// Delete's widest scope, judged as the menu opens; null: no Delete.
  final MessageDeleteScope? delete;

  /// Edit's conversation composer (its draft scope), judged with Delete:
  /// where unsaved text goes. Null: no Edit.
  final String? edit;

  /// Runs [choice] when it is one of these entries. Mark as Unread is one
  /// `POST /channels/{id}/unread` and a count reload, as Web's; a failure
  /// leaves the reloaded counts and no message, as Web's.
  Future<void> run(
    BuildContext context,
    WorkspaceController w,
    RaftMessage message,
    String choice, {
    required String Function() time,
    required ValueChanged<String> quote,
  }) async {
    final unread = switch (choice) {
      'mark-thread-unread' => markThread,
      'mark-conversation-unread' => markConversation,
      _ => null,
    };
    if (unread != null) {
      if (choice == 'mark-thread-unread' && unread == w.threadChannelId) {
        return w.conversationReads.markOpenThreadUnread(unread);
      }
      return w.conversationReads.markUnread(unread).catchError((_) {});
    }
    if (choice == 'view-context') {
      final view = viewContext;
      if (view != null) {
        unawaited(AgentContextViewStore.of(w).openFor(view));
      }
      return;
    }
    if (choice == 'edit') {
      if (edit case final scope?) {
        startInlineMessageEdit(context, w, message, composerScope: scope);
      }
      return;
    }
    if (choice == 'forward' && isGuest(w)) return;
    await switch (choice) {
      'forward' => forwardMessages(context, w, [message]),
      'delete' when delete != null => showMessageDeleteDialog(
        context,
        w,
        message,
        forEveryone: delete == MessageDeleteScope.everyone,
      ),
      'select-text' => showMessageSelectTextSheet(
        context,
        senderName: messageSenderName(context, message),
        time: time(),
        markdown: inlineQuoteFallbackMarkdown(message.content),
        onQuote: quote,
      ),
      _ => null,
    };
  }
}
