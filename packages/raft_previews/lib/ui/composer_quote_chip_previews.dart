import 'package:flutter/material.dart';
import 'package:raft_previews/previews.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_ui/src/composer_quote_chip.dart';

@RaftPreviews('Composer quote chip', size: Size(390, 140))
Widget composerQuoteChipPreview() {
  var showAuthor = true;
  var showRestored = true;
  return StatefulBuilder(
    builder: (context, setState) => Padding(
      padding: const EdgeInsets.all(RaftSpace.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: RaftSpace.x2,
        children: [
          if (showAuthor)
            RaftComposerQuoteChip(
              author: 'Alice',
              avatar: const RaftAvatarSlot(
                name: 'Alice',
                agent: false,
                slot: RaftAvatarSlotContext.previewMini,
              ),
              excerpt: 'Use the frozen route and compare both viewports.',
              onRemove: () => setState(() => showAuthor = false),
            ),
          if (showRestored)
            RaftComposerQuoteChip(
              excerpt: '',
              onRemove: () => setState(() => showRestored = false),
            ),
        ],
      ),
    ),
  );
}
