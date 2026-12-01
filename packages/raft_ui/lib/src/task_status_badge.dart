import 'package:flutter/material.dart';

import 'icons.dart';
import 'mounted_task_chip.dart';
import 'panel_layout.dart' show RaftCssText;
import 'raft/ui_tokens.dart' show raftChromeBlend;
import 'theme.dart';

RaftMessageTaskStatus raftTaskStatusOf(String status) => switch (status) {
  'backlog' => RaftMessageTaskStatus.backlog,
  'in_progress' => RaftMessageTaskStatus.inProgress,
  'in_review' => RaftMessageTaskStatus.inReview,
  'done' => RaftMessageTaskStatus.done,
  'closed' => RaftMessageTaskStatus.closed,
  _ => RaftMessageTaskStatus.todo,
};

class RaftTaskStatusBadge extends StatelessWidget {
  const RaftTaskStatusBadge({
    super.key,
    required this.status,
    required this.label,
    this.trailing,
    this.labelHidden = false,
    this.backdrop,
  });
  final RaftMessageTaskStatus status;
  final String label;
  final Widget? trailing;
  final Color? backdrop;

  final bool labelHidden;

  @override
  Widget build(BuildContext context) {
    final tokens = RaftTokens.of(context);
    final recipe = RaftMessageTaskChipRecipe(tokens, status);
    final inherited = DefaultTextStyle.of(context).style;
    final style = recipe.textStyle.copyWith(
      fontFamily: inherited.fontFamily,
      decoration: TextDecoration.none,
      fontFamilyFallback: inherited.fontFamilyFallback,
    );
    final border = Border.fromBorderSide(recipe.side());
    final fill = recipe.background;
    final background = backdrop?.a == 1 && fill.a > 0 && fill.a < 1
        ? raftChromeBlend(fill, backdrop!)
        : fill;
    final icon = RaftMessageTaskStatusIcon(
      status: status,
      color: recipe.iconForeground,
    );
    final badge = Container(
      constraints: BoxConstraints(minHeight: recipe.chipHeight),
      padding: recipe.padding,
      decoration: BoxDecoration(
        color: background,
        borderRadius: recipe.radius,
        border: labelHidden ? null : border,
      ),
      foregroundDecoration: labelHidden
          ? BoxDecoration(borderRadius: recipe.radius, border: border)
          : null,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: recipe.gap,
        children: [
          icon,
          if (!labelHidden)
            Flexible(
              child: RaftCssText(
                label,
                style: style,
                controlLabel: true,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ?trailing,
        ],
      ),
    );
    if (!labelHidden) return badge;
    return Semantics(
      label: label,
      container: true,
      child: ExcludeSemantics(child: badge),
    );
  }
}

class RaftBadgeEditPencil extends StatelessWidget {
  const RaftBadgeEditPencil({super.key, required this.color});
  final Color color;
  @override
  Widget build(BuildContext context) => Opacity(
    opacity: .4,
    child: RaftIcon(RaftGlyph.pencil, size: 10, color: color),
  );
}
