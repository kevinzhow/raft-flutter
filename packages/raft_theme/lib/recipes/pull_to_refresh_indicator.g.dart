// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `pullToRefreshIndicator`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `platform` axis of `pullToRefreshIndicator` (default `default`); `css` is the value as written in the raft-ui source.
enum RaftPullToRefreshIndicatorRecipePlatform {
  default_('default'), android('android');
  const RaftPullToRefreshIndicatorRecipePlatform(this.css); final String css;
}

/// Resolved slots of [RaftPullToRefreshIndicatorRecipe].
class RaftPullToRefreshIndicatorRecipeStyle {
  const RaftPullToRefreshIndicatorRecipeStyle({
    required this.root, required this.surface, required this.spinner, required this.status});
  final RaftSlotStyle root, surface, spinner, status;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'surface': surface, 'spinner': spinner, 'status': status};
}

/// raft-ui recipe `pullToRefreshIndicator` (`dist/components/pull-to-refresh/pull-to-refresh-indicator.mjs`, index.mjs:33024).
///
/// Used by: PullToRefreshIndicator.
abstract final class RaftPullToRefreshIndicatorRecipe {
  static const String recipeName = 'pullToRefreshIndicator';
  static const List<String> slotNames = ['root', 'surface', 'spinner', 'status'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('platform', ['default', 'android'], 'default', false)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftPullToRefreshIndicatorRecipeStyle resolve({
    RaftPullToRefreshIndicatorRecipePlatform? platform, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([platform?.css], states, tokens);
    return RaftPullToRefreshIndicatorRecipeStyle(root: s[0], surface: s[1], spinner: s[2], status: s[3]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1518, 2970, 2741, 2050, 2848, 2665, 2045, 2465, 2905, 1486, 1494, 2334, 1206],
    [1518, 2045, 2050, 2782],
    [2914, 1486, 1494, 2334, 1968, 1967, 1966],
    [2784],
    [1518, 2970, 2741, 2050, 2848, 2790, 2886, 2994, 1785, 2466],
    [1518, 2045, 2050, 729, 2037, 2886, 2356, 2752, 2699, 973, 2736, 2919, 2911, 1486, 1494, 2334, 1206, 1205, 1088, 1086, 1087],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3], [4, 5, 2, 3],
  ];
}
