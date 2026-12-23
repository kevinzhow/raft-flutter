import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';

/// Opens a `#channel msg=<id>` ref: Web MessageItem `handleOpenMessageRef` ->
/// `nav.toMessage` -> messageStore `loadMessageContext`. When the channel's
/// context read can't find the message (none such, not readable, or kept
/// outside the channel and its threads, e.g. in a task's discussion), the
/// channel opens at its latest messages and ChatPanel says so with a warning
/// toast (`message.chatPanel.messageNotFound` / `messageNotFoundHint`): where
/// the reader is, not in a banner at the top of the list.
///
/// The toast host and the copy are read before the jump: the tapped row is
/// gone once another channel opens.
Future<void> openMessageRef(
  BuildContext context,
  Future<void> Function(Future<void> Function(WorkspaceController)) navigate,
  String channelId,
  String messageId,
) {
  final toasts = RaftToastHost.maybeOf(context);
  final title = raftText(context, 'Message not found');
  final hint = raftText(context, "The link may be wrong, or you can't see it.");
  return navigate((host) async {
    // Only for the account and server the ref was opened in, while that
    // channel is still the one shown (contextLoadError binds to it).
    (Object?, Object?, Object?) account() =>
        (host.client.generation, host.client.user?.id, host.server?.id);
    final opened = account();
    await host.jumpToMessage(channelId, messageId);
    final domain = host.messageDomain.source ?? host.messageDomain;
    if (opened != account() ||
        host.channel?.id != channelId ||
        domain.contextLoadError != MessageContextLoadError.notFound) {
      return;
    }
    toasts?.show(title, description: hint, tone: RaftToastRecipeTone.warning);
  });
}
