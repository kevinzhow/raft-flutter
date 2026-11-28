// SelectionToolbar from raft-ui and SelectModeToolbar from Web.
import 'package:flutter/material.dart';

import 'raft/ui_tokens.dart';
import 'recipe_surface.dart';
import 'recipes/selection_toolbar.g.dart' as published;
import 'theme.dart';
import 'tokens/raft_tokens.g.dart';

class RaftSelectionToolbarRecipe {
  const RaftSelectionToolbarRecipe(this.tokens);
  final RaftTokens tokens;

  published.RaftSelectionToolbarRecipeStyle get _slots =>
      published.RaftSelectionToolbarRecipe.resolve(tokens: tokens.recipeTokens);

  EdgeInsets get inset => EdgeInsets.symmetric(
    horizontal: tokens.desktop
        ? RaftDesktopMetrics.headerAir
        : RaftLight.headerAir,
  );
  double get minimumHeight =>
      tokens.desktop ? RaftDesktopMetrics.headerHeight : RaftLight.headerHeight;
  double get gap => _slots.root.length('gap') ?? 8;
  double get actionGap => _slots.actions.length('gap') ?? 4;
  // SelectModeToolbar uses the same --surface-inset as the composer.
  double get horizontalInset =>
      tokens.size('space.composerHostInline', fallback: 20);
  Color get background => tokens.popover;
  BoxDecoration get decoration => RaftCssBoxDecoration(
    color: background,
    borderRadius: _slots.root.borderRadius,
    // The Web host applies ring-inset to the toolbar.
    border: Border.all(color: tokens.ui.lineSeam),
    boxShadow: [
      for (final layer in tokens.shadowLayers('shadow.float').reversed)
        if (!layer.inset)
          BoxShadow(
            color: layer.color,
            offset: layer.offset,
            blurRadius: raftCssBlurRadius(layer.blur),
            spreadRadius: layer.spread,
          ),
    ],
  );
  TextStyle get count => tokens.scale(
    tokens.typeSlot('control'),
    weight: FontWeight.w700,
    color: tokens.ui.foreground,
  );
}
