import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import '../platform/conversation_bubbles.dart';
import 'channel_side_cards.dart';
import 'channel_side_store.dart';
import 'chat_object_window.dart';

/// The conversation header's buttons as one menu while Raft is shown in an
/// Android bubble, which has no room for them beside the name; null elsewhere.
Widget? bubbleHeaderMenu(
  BuildContext context,
  WorkspaceController w, {
  required VoidCallback onSearch,
  required VoidCallback onSettings,
}) {
  final window = ConversationBubbles.instance.window;
  if (window == null) return null;
  final label = raftText(context, 'More actions');
  RaftMenuEntry entry(String source, RaftGlyph glyph, VoidCallback onPressed) =>
      RaftMenuEntry(
        label: raftText(context, source),
        glyph: glyph,
        onPressed: onPressed,
      );
  void side(ChannelSideCard card) =>
      ChannelSideCards.press(w, card, shown: ChannelSideCards.isOpen(w, card));
  return RaftDropdownMenu(
    key: const Key('bubble-header-menu'),
    label: label,
    kind: RaftMenuKind.dropdownMenu,
    align: RaftDropdownAlign.end,
    entries: [
      entry('Search', RaftGlyph.search, onSearch),
      if (ChannelSideCards.enabled(w)) ...[
        entry('Tasks', RaftGlyph.listTodo, () => side(ChannelSideCard.tasks)),
        entry('Files', RaftGlyph.paperclip, () => side(ChannelSideCard.files)),
      ],
      entry('Settings', RaftGlyph.settings, onSettings),
      const RaftMenuEntry.separator(),
      entry(
        'Open in Rafft',
        RaftGlyph.panelsTopLeft,
        () => unawaited(
          openObjectWindowInMain(
            context,
            window,
            chatObjectWindowMainLocation(w, window.object),
          ),
        ),
      ),
    ],
    triggerBuilder: (context, focus, onPressed) =>
        RaftThreadOverflowAction(label: label, onPressed: onPressed),
  );
}
