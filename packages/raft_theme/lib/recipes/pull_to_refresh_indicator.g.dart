// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `pullToRefreshIndicator`.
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

/// raft-ui recipe `pullToRefreshIndicator` (`dist/components/pull-to-refresh/pull-to-refresh-indicator.mjs`, index.mjs:33029).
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
    [1522, 2977, 2748, 2054, 2855, 2672, 2049, 2469, 2912, 1490, 1498, 2338, 1210],
    [1522, 2049, 2054, 2789],
    [2921, 1490, 1498, 2338, 1972, 1971, 1970],
    [2791],
    [1522, 2977, 2748, 2054, 2855, 2797, 2893, 3001, 1789, 2470],
    [1522, 2049, 2054, 733, 2041, 2893, 2360, 2759, 2706, 977, 2743, 2926, 2918, 1490, 1498, 2338, 1210, 1209, 1092, 1090, 1091],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3], [4, 5, 2, 3],
  ];
}
