import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/quote_content.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/received_message_quote.dart';
import '../data/workspace_controller.dart';
import 'sender_avatar_projection.dart';

/// Keep ordinary Markdown and unresolved excerpts on the existing body path.
Widget? receivedQuoteProse(
  BuildContext context, {
  required WorkspaceController workspace,
  required RaftMessage carrier,
  required Widget Function(String content) prose,
  required ReceivedQuoteFocus onFocus,
}) {
  final quotes = receivedQuotes(workspace.messageDomain, carrier);
  if (quotes.isEmpty) return null;
  final blocks = RaftQuoteDraft.parse(carrier.content).parts;
  final children = <Widget>[];
  var quoteIndex = 0;
  var hasVerifiedChip = false;
  for (final block in blocks) {
    if (block case RaftQuoteText(:final text)) {
      if (text.trim().isNotEmpty) children.add(prose(text));
      continue;
    }
    final quote = quotes[quoteIndex++];
    final reference = block as RaftQuoteReference;
    if (quote == null ||
        raftQuoteShortId(quote.messageId) !=
            raftQuoteShortId(reference.messageId)) {
      children.add(prose(raftFormatSelectedTextQuote(reference.excerpt)));
      continue;
    }
    hasVerifiedChip = true;
    children.add(
      RaftComposerQuoteChip(
        author: quote.authorName,
        excerpt: reference.excerpt,
        partial: quote.isPartial,
        avatar: _quotedAvatar(workspace, carrier.channelId, quote),
        onOpen: () => _jump(context, workspace, carrier, quote, onFocus),
      ),
    );
  }
  if (!hasVerifiedChip) return null;
  return Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: RaftSpace.x1_5,
    children: children,
  );
}

Widget? _quotedAvatar(
  WorkspaceController workspace,
  String channelId,
  ReceivedMessageQuote quote,
) {
  final root = workspace.presentedThreadParent;
  final source =
      workspace.messageDomain.ledger.message(channelId, quote.messageId) ??
      (channelId == workspace.threadChannelId && quote.messageId == root?.id
          ? root?.json
          : null);
  if (source == null || source['deletedAt'] != null) return null;
  final sender = RaftMessage(source);
  if (sender.senderId.isEmpty) return null;
  final directory = workspace.entityDirectory;
  final sourceServer = source['sourceServerId'];
  final local = sourceServer == null || sourceServer == workspace.server?.id;
  final avatar = projectSenderAvatar(
    origin: workspace.client.origin,
    senderId: sender.senderId,
    senderType: sender.string('senderType'),
    agents: local ? directory.authorAgents : const [],
    members: local ? directory.authorMembers : const [],
    currentUser: local ? workspace.client.user?.json : null,
    carriedAvatarUrl: switch (source['senderAvatarUrl']) {
      final String url => url,
      _ => null,
    },
    externalAuthor: switch (sender.json['externalAuthor']) {
      final Map<String, dynamic> author => author,
      _ => null,
    },
  );
  final (kind, contentKind) = switch (avatar.kind) {
    'agent' => (RaftAvatarKind.agent, RaftAvatarContentKind.agent),
    'app' => (RaftAvatarKind.app, RaftAvatarContentKind.app),
    _ => (RaftAvatarKind.human, RaftAvatarContentKind.human),
  };
  return RaftAvatar(
    name: quote.authorName,
    kind: kind,
    mountedContext: RaftMountedAvatarContext.previewMini,
    content: RaftAvatarContent(
      name: quote.authorName,
      kind: contentKind,
      uploadedUrl: avatar.uploadedUrl,
      pixelKey: avatar.pixelKey,
      fallback: const RaftMountedAvatarFallback(
        avatarContext: RaftMountedAvatarContext.previewMini,
      ),
    ),
  );
}

Future<void> _jump(
  BuildContext context,
  WorkspaceController workspace,
  RaftMessage carrier,
  ReceivedMessageQuote quote,
  ReceivedQuoteFocus onFocus,
) async {
  if (!context.mounted) return;
  final outcome = await jumpToReceivedQuote(
    workspace.messageDomain,
    carrier,
    quote,
    onFocus: onFocus,
  );
  if (!context.mounted) return;
  final message = switch (outcome) {
    ReceivedQuoteJump.unavailable => "Original message isn't available",
    ReceivedQuoteJump.failed => 'Could not open the quoted message',
    ReceivedQuoteJump.opened || ReceivedQuoteJump.stale => null,
  };
  if (message != null) {
    showRaftToast(
      context,
      message,
      tone: outcome == ReceivedQuoteJump.unavailable
          ? RaftToastRecipeTone.info
          : RaftToastRecipeTone.error,
    );
  }
}
