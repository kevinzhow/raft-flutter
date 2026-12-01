import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/reaction_favorite.dart';

enum MessageHoverToolbarAction { reaction, thread, forward, bookmark, more }

List<MessageHoverToolbarAction> messageHoverToolbarActions({
  required bool showThread,
  required bool canReact,
  required bool canForward,
  required bool canMore,
}) => [
  if (canReact) MessageHoverToolbarAction.reaction,
  if (showThread) MessageHoverToolbarAction.thread,
  if (canForward) MessageHoverToolbarAction.forward,
  MessageHoverToolbarAction.bookmark,
  if (canMore) MessageHoverToolbarAction.more,
];

String quickReactionLabel(
  BuildContext context,
  String emoji, {
  required bool reacted,
}) => emoji == defaultFavoriteReaction
    ? raftText(context, reacted ? 'Remove like' : 'Like')
    : raftFormat(context, reacted ? 'Remove {emoji}' : 'React with {emoji}', {
        'emoji': emoji,
      });

class MessageHoverToolbar extends StatefulWidget {
  const MessageHoverToolbar({
    super.key,
    required this.messageId,
    required this.saved,
    required this.favorite,
    required this.reacted,
    required this.reactionOpen,
    required this.moreOpen,
    this.onThread,
    this.onReact,
    this.onReactionPicker,
    this.onForward,
    this.onSave,
    this.onMore,
  });
  final String messageId;
  final bool saved, reactionOpen, moreOpen;

  final String Function() favorite;

  final bool Function(String emoji) reacted;
  final VoidCallback? onThread, onForward, onSave;

  final ValueChanged<String>? onReact;

  final ValueChanged<BuildContext>? onReactionPicker;
  final ValueChanged<BuildContext>? onMore;

  @override
  State<MessageHoverToolbar> createState() => _MessageHoverToolbarState();
}

class _MessageHoverToolbarState extends State<MessageHoverToolbar> {
  late String favorite = widget.favorite();

  @override
  Widget build(BuildContext context) {
    final id = widget.messageId;
    final actions = messageHoverToolbarActions(
      showThread: widget.onThread != null,
      canReact: widget.onReact != null,
      canForward: widget.onForward != null,
      canMore: widget.onMore != null,
    );
    return RaftMessageToolbar(
      children: [
        for (final action in actions)
          switch (action) {
            MessageHoverToolbarAction.reaction => Builder(
              key: ValueKey('message-react-$id'),
              builder: (anchor) {
                final reacted = widget.reacted(favorite);
                final label = quickReactionLabel(
                  context,
                  favorite,
                  reacted: reacted,
                );
                return RaftMessageToolbarAction(
                  key: ValueKey('message-quick-react-$id'),
                  label: label,
                  tooltip: raftFormat(
                    context,
                    '{action} · hover for more reactions',
                    {'action': label},
                  ),
                  tooltipDelay: const Duration(milliseconds: 250),
                  icon: RaftReactionGlyph(favorite, size: 16),
                  pressed: reacted,
                  popupOpen: widget.reactionOpen,
                  onPressed: () => widget.onReact!(favorite),
                  onTouchPressed: widget.onReactionPicker == null
                      ? null
                      : () => widget.onReactionPicker!(anchor),
                  onRest: widget.onReactionPicker == null
                      ? null
                      : () => widget.onReactionPicker!(anchor),
                );
              },
            ),
            MessageHoverToolbarAction.thread => RaftMessageToolbarAction(
              key: ValueKey('message-thread-$id'),
              label: raftText(context, 'Reply in thread'),
              icon: const RaftMessageThreadGlyph(),
              onPressed: widget.onThread,
            ),
            MessageHoverToolbarAction.forward => RaftMessageToolbarAction(
              key: ValueKey('message-forward-$id'),
              label: raftText(context, 'Forward'),
              icon: const RaftIcon(RaftGlyph.forward, size: 13),
              onPressed: widget.onForward,
            ),
            MessageHoverToolbarAction.bookmark => RaftMessageToolbarAction(
              key: ValueKey('message-save-$id'),
              label: raftText(
                context,
                widget.saved ? 'Remove from Saved' : 'Save',
              ),
              icon: RaftIcon(
                widget.saved ? RaftGlyph.bookmarkMinus : RaftGlyph.bookmark,
                size: 13,
              ),
              active: widget.saved,
              onPressed: widget.onSave,
            ),
            MessageHoverToolbarAction.more => Builder(
              key: ValueKey('message-more-$id'),
              builder: (anchor) => RaftMessageToolbarAction(
                label: raftText(context, 'More actions'),
                icon: const RaftIcon(RaftGlyph.ellipsis, size: 13),
                popupOpen: widget.moreOpen,
                onPressed: () => widget.onMore!(anchor),
              ),
            ),
          },
      ],
    );
  }
}
