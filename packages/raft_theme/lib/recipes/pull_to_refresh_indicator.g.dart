// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `pullToRefreshIndicator`.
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

/// raft-ui recipe `pullToRefreshIndicator` (`dist/components/pull-to-refresh/pull-to-refresh-indicator.mjs`, index.mjs:30783).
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
    [1442, 2797, 2579, 1931, 2684, 2511, 1926, 2327, 2741, 1410, 1417, 2211, 1145],
    [1442, 1926, 1931, 2620],
    [2749, 1410, 1417, 2211, 1870, 1869, 1868],
    [2622],
    [1442, 2797, 2579, 1931, 2684, 2628, 2722, 2820, 1696, 2328],
    [1442, 1926, 1931, 697, 1919, 2722, 2228, 2590, 2543, 927, 2576, 2753, 2746, 1410, 1417, 2211, 1145, 1144, 1038, 1036, 1037],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3], [4, 5, 2, 3],
  ];
}
