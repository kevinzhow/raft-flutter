import 'package:flutter/widgets.dart';

import 'package:raft_theme/recipes/popover.g.dart' as raft_popover;

import 'recipe_surface.dart';
import 'space.dart';
import 'theme.dart';

/// What goes inside a raft-ui `PopoverContent`: a `PopoverBody` holding an
/// optional `PopoverTitle` and `PopoverDescription` above its content, then
/// `PopoverActions`, each with the padding, gaps and text of the `popover`
/// recipe.
///
/// The surface itself is [RaftPopoverSurface]'s and the placement the anchor's;
/// this is only what fills them. A popover with a body alone draws no actions
/// row, and the body keeps the recipe's `last:pb-4` when it is the last child.
class RaftPopoverPanel extends StatelessWidget {
  const RaftPopoverPanel({
    super.key,
    this.title,
    this.description,
    this.body = const [],
    this.actions = const [],
  });

  /// `PopoverTitle`, the first line of the body.
  final String? title;

  /// `PopoverDescription`, under the title.
  final String? description;

  /// What the body says, under the title and description, stacked with the
  /// body slot's own row gap.
  final List<Widget> body;

  /// `PopoverActions`, at the end of the line and wrapping when they must.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final tokens = t.recipeTokens;
    raft_popover.RaftPopoverRecipeStyle resolve(List<String> extra) =>
        raft_popover.RaftPopoverRecipe.resolve(
          states: t.recipeStates(extra: extra),
          tokens: tokens,
        );
    final slots = resolve(const []);
    // `last:pb-4` on whichever slot ends the popover.
    final lastSlots = resolve(const ['last-child']);
    final base = DefaultTextStyle.of(context).style;
    final bodySlot = actions.isEmpty ? lastSlots.body : slots.body;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: bodySlot.padding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: bodySlot.rowGap ?? 0,
            children: [
              if (title != null)
                Text(title!, style: slots.title.text(tokens, base: base)),
              if (description != null)
                Text(
                  description!,
                  style: slots.description.text(tokens, base: base),
                ),
              ...body,
            ],
          ),
        ),
        if (actions.isNotEmpty)
          Padding(
            padding: lastSlots.actions.padding,
            child: Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: lastSlots.actions.columnGap ?? RaftSpace.x2,
              runSpacing: lastSlots.actions.rowGap ?? RaftSpace.x2,
              children: actions,
            ),
          ),
      ],
    );
  }
}
