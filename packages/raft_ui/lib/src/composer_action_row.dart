import 'package:flutter/material.dart';

import 'composer_recipe.dart';
import 'icons.dart';
import 'theme.dart';

class RaftComposerActionRow extends StatelessWidget {
  const RaftComposerActionRow({
    super.key,
    required this.recipe,
    required this.onSend,
    this.submitEnabled = true,
    this.busy = false,
    this.enabled = true,
    this.onImagePick,
    this.onAttach,
    this.taskAction,
    this.submitTooltip,
    this.spinner = false,
    this.hint,
    this.inset,
  });
  final RaftComposerRecipe recipe;
  final VoidCallback onSend;
  final bool submitEnabled, busy, enabled, spinner;
  final VoidCallback? onImagePick, onAttach;
  final Widget? taskAction;
  final String? submitTooltip, hint;

  final EdgeInsets? inset;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final left = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!recipe.compact && onImagePick != null)
          RaftComposerAction(
            glyph: RaftGlyph.imagePlus,
            tooltip: 'Attach Media',
            onPressed: busy || !enabled ? null : onImagePick,
          ),
        if (!recipe.compact && onImagePick != null && onAttach != null)
          SizedBox(width: recipe.actionGap),
        if (!recipe.compact && onAttach != null)
          RaftComposerAction(
            glyph: RaftGlyph.paperclip,
            tooltip: 'Attach File',
            onPressed: busy || !enabled ? null : onAttach,
          ),
      ],
    );
    final right = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (hint != null) ...[
          Flexible(
            child: Text(
              hint!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: recipe.suggestionMeta.copyWith(
                color: t.colors['foreground-placeholder'],
              ),
            ),
          ),
          SizedBox(width: recipe.metaGap),
        ],
        if (taskAction != null) ...[
          Flexible(
            child: KeyedSubtree(
              key: const ValueKey('composer-task-action-slot'),
              child: taskAction!,
            ),
          ),
          SizedBox(width: recipe.metaGap),
        ],
        RaftComposerAction(
          key: const ValueKey('composer-submit'),
          glyph: RaftGlyph.send,
          tooltip: submitTooltip ?? 'Send',
          submit: true,
          busy: busy,
          spinner: spinner,
          onPressed: submitEnabled ? onSend : null,
        ),
      ],
    );
    return Transform.translate(
      offset: inset == null ? recipe.toolbarPaintOffset : Offset.zero,
      child: Padding(
        key: const ValueKey('composer-toolbar-slot'),
        padding: inset ?? recipe.toolbarInset,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            left,
            SizedBox(width: recipe.toolbarGap),
            Flexible(child: right),
          ],
        ),
      ),
    );
  }
}
