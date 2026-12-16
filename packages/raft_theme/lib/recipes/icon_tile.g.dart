// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `iconTile`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `variant` axis of `iconTile` (default `default`); `css` is the value as written in the raft-ui source.
enum RaftIconTileRecipeVariant {
  default_('default'), warning('warning'), information('information');
  const RaftIconTileRecipeVariant(this.css); final String css;
}

/// `size` axis of `iconTile` (default `md`); `css` is the value as written in the raft-ui source.
enum RaftIconTileRecipeSize {
  xs('xs'), sm('sm'), md('md'), lg('lg');
  const RaftIconTileRecipeSize(this.css); final String css;
}

/// Resolved slots of [RaftIconTileRecipe].
class RaftIconTileRecipeStyle {
  const RaftIconTileRecipeStyle({required this.root});
  final RaftSlotStyle root;
  Map<String, RaftSlotStyle> get slots => {'root': root};
}

/// raft-ui recipe `iconTile` (`dist/components/icon-tile/icon-tile.mjs`, index.mjs:17080).
///
/// Used by: IconTile.
abstract final class RaftIconTileRecipe {
  static const String recipeName = 'iconTile';
  static const List<String> slotNames = ['root'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('variant', ['default', 'warning', 'information'], 'default', false),
    RaftRecipeAxis('size', ['xs', 'sm', 'md', 'lg'], 'md', false)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftIconTileRecipeStyle resolve({
    RaftIconTileRecipeVariant? variant, RaftIconTileRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([variant?.css, size?.css], states, tokens);
    return RaftIconTileRecipeStyle(root: s[0]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2023, 2741, 2045, 2050, 2704, 499, 952, 2848, 2770, 488],
    [2023, 2741, 2045, 2050, 499, 952, 2848, 2771, 2694, 484],
    [2023, 2741, 2045, 2050, 499, 952, 2848, 2772, 2696, 489],
    [2023, 2741, 2045, 2050, 499, 952, 2848, 2773, 2695, 490],
    [2023, 2741, 2045, 2050, 2704, 499, 995, 2843, 2770, 488],
    [2023, 2741, 2045, 2050, 499, 995, 2843, 2771, 2694, 484],
    [2023, 2741, 2045, 2050, 499, 995, 2843, 2772, 2696, 489],
    [2023, 2741, 2045, 2050, 499, 995, 2843, 2773, 2695, 490],
    [2023, 2741, 2045, 2050, 2704, 499, 965, 2843, 2770, 488],
    [2023, 2741, 2045, 2050, 499, 965, 2843, 2771, 2694, 484],
    [2023, 2741, 2045, 2050, 499, 965, 2843, 2772, 2696, 489],
    [2023, 2741, 2045, 2050, 499, 965, 2843, 2773, 2695, 490],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0], [1], [2], [3], [4], [5], [6], [7], [8], [9], [10], [11],
  ];
}
