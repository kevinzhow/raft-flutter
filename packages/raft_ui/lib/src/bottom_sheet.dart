import 'package:flutter/material.dart';

import 'recipe_surface.dart';
import 'recipes/card.g.dart';
import 'recipes/recipe_runtime.dart' show RaftRecipeStates;
import 'recipes/token_binding.dart';
import 'system_inset.dart';
import 'theme.dart';

class RaftBottomSheet extends StatelessWidget {
  const RaftBottomSheet({
    super.key,
    required this.child,
    this.maxWidth = 448,
    this.contentPadding = EdgeInsets.zero,
    this.safeBottom,
  });
  final Widget child;
  final double maxWidth;

  final EdgeInsets contentPadding;

  final double? safeBottom;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final rt = RaftRecipeTokens(t);
    final root = RaftCardRecipe.resolve(
      states: RaftRecipeStates({if (t.dark) RaftRecipeStates.dark}),
      tokens: rt,
    ).root;
    final inset = safeBottom ?? raftBottomInset(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(12, 12, 12, inset > 12 ? inset : 12),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: RaftRecipeBox(
            style: root.withCssUsedBorderWidths(),
            tokens: rt,
            width: double.infinity,
            padding: contentPadding,
            applyText: false,
            decorationOverride: (d) => d.copyWith(
              color: d.color,
              boxShadow: t.themeShadows.xl.paintOrder,
            ),
            child: DefaultTextStyle.merge(
              style: root.textStyle(rt),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
