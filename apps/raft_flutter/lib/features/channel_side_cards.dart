import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/raft_navigation_history.dart';
import '../data/workspace_controller.dart';
import 'channel_side_flags.dart';
import 'channel_side_store.dart';
import 'channel_side_web_preview.dart';

abstract final class ChannelSideCards {
  static bool enabled(WorkspaceController w) {
    final channel = w.channel;
    return channel != null &&
        channel.type != 'thread' &&
        ChannelSideFlags.of(w).taskV2;
  }

  static bool isOpen(WorkspaceController w, ChannelSideCard card) =>
      enabled(w) &&
      (ChannelSideStore.of(w).cardOpen(card) ||
          w.location.chatTab == card.name);

  static List<ChannelSideCard> open(WorkspaceController w) => [
    for (final card in ChannelSideCard.values)
      if (isOpen(w, card)) card,
  ];

  static void close(WorkspaceController w, ChannelSideCard card) {
    ChannelSideStore.of(w).setCardOpen(card, false);
    if (w.server != null && w.location.chatTab == card.name) {
      w.navigation.navigate(
        w.location.withQuery({'chatTab': null}),
        kind: RaftNavigationKind.replace,
      );
      w.notifyListeners();
    }
  }

  static void toggle(WorkspaceController w, ChannelSideCard card) {
    if (isOpen(w, card)) {
      close(w, card);
    } else {
      ChannelSideStore.of(w).setCardOpen(card, true);
    }
  }

  static bool closeCovering(WorkspaceController w) {
    final cards = open(w);
    final preview = WebPreviewStore.of(w);
    final page = preview.pageFor(w.channel?.id);
    final onTop =
        page != null &&
        (cards.isEmpty ||
            ChannelSideStore.of(w).activeCard([
                  for (final card in cards) card.name,
                  appCardKey,
                ]) ==
                appCardKey);
    if (onTop) {
      preview.close();
      return true;
    }
    if (cards.isEmpty) return false;
    for (final card in cards) {
      close(w, card);
    }
    return true;
  }

  static const appCardKey = 'app';
}

List<Widget> channelSideToggles(BuildContext context, WorkspaceController w) {
  if (!ChannelSideCards.enabled(w)) return const [];
  final tasks = ChannelSideCards.isOpen(w, ChannelSideCard.tasks);
  final files = ChannelSideCards.isOpen(w, ChannelSideCard.files);
  return [
    raftConversationHeaderToggle(
      key: const Key('channel-tasks-toggle'),
      glyph: RaftGlyph.listTodo,
      label: raftText(context, tasks ? 'Close Tasks' : 'Open Tasks'),
      pressed: tasks,
      onPressed: () => ChannelSideCards.toggle(w, ChannelSideCard.tasks),
    ),
    raftConversationHeaderToggle(
      key: const Key('channel-files-toggle'),
      glyph: RaftGlyph.paperclip,
      label: raftText(context, files ? 'Close files' : 'Open files'),
      pressed: files,
      onPressed: () => ChannelSideCards.toggle(w, ChannelSideCard.files),
    ),
  ];
}

Widget channelSideListener(WorkspaceController w, WidgetBuilder builder) =>
    ListenableBuilder(
      listenable: Listenable.merge([
        ChannelSideFlags.of(w),
        ChannelSideStore.of(w),
      ]),
      builder: (context, _) => builder(context),
    );

VoidCallback? channelBackClosingSide(
  WorkspaceController w,
  VoidCallback? back,
) {
  if (back == null) return null;
  return () {
    if (!ChannelSideCards.closeCovering(w)) back();
  };
}
