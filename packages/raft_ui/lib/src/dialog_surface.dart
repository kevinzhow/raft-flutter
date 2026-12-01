import 'package:flutter/widgets.dart';

import 'recipe_surface.dart';
import 'recipe_background_scope.dart';
import 'dialog_slots.dart';
import 'recipes/dialog.g.dart';
import 'recipes/dialog_surface.g.dart';
import 'recipes/recipe_runtime.dart';
import 'theme.dart';

class RaftDialogSurface extends StatelessWidget {
  const RaftDialogSurface({super.key, required this.child, this.surfaceStyle});

  final Widget child;
  final RaftSlotStyle? surfaceStyle;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final style = raftDialogSlot(
      t,
      surfaceStyle ??
          RaftDialogSurfaceRecipe.resolve(
            states: t.recipeStates(),
            tokens: t.recipeTokens,
          ).root,
      'content',
    );
    return RaftRecipeBox(
      style: style,
      tokens: t.recipeTokens,
      clip: true,
      child: RaftRecipeBackgroundScope(
        style: style,
        tokens: t.recipeTokens,
        child: child,
      ),
    );
  }
}

class RaftDialogNested extends InheritedWidget {
  const RaftDialogNested({super.key, required super.child});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RaftDialogNested>() != null;

  @override
  bool updateShouldNotify(RaftDialogNested oldWidget) => false;
}

class RaftDialogBackdrop extends StatelessWidget {
  const RaftDialogBackdrop({super.key, required this.child, this.nested});

  final Widget child;
  final bool? nested;

  static RaftSlotStyle overlayOf(BuildContext context, {bool? nested}) {
    final t = RaftTokens.of(context);
    if (nested ?? RaftDialogNested.of(context)) {
      return RaftDialogRecipe.resolveProps(
        {'nested': 'true'},
        states: t.recipeStates(),
        tokens: t.recipeTokens,
      )['overlay']!;
    }
    return RaftDialogRecipe.resolve(
      states: t.recipeStates(),
      tokens: t.recipeTokens,
    ).overlay;
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final style = overlayOf(context, nested: nested);
    return LayoutBuilder(
      builder: (context, constraints) => Stack(
        fit: constraints.hasBoundedWidth && constraints.hasBoundedHeight
            ? StackFit.expand
            : StackFit.passthrough,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: RaftRecipeBox(style: style, tokens: t.recipeTokens),
            ),
          ),
          child,
        ],
      ),
    );
  }
}
