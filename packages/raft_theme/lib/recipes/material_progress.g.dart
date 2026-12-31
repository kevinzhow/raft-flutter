// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `materialProgress`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftMaterialProgressRecipe].
class RaftMaterialProgressRecipeStyle {
  const RaftMaterialProgressRecipeStyle({
    required this.root, required this.determinate, required this.arc, required this.arrow,
    required this.indeterminate});
  final RaftSlotStyle root, determinate, arc, arrow, indeterminate;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'determinate': determinate, 'arc': arc, 'arrow': arrow, 'indeterminate': indeterminate};
}

/// raft-ui recipe `materialProgress` (`dist/components/pull-to-refresh/pull-to-refresh-material-progress.mjs`, index.mjs:32962).
///
/// Used by: PullToRefreshIndicator.
abstract final class RaftMaterialProgressRecipe {
  static const String recipeName = 'materialProgress';
  static const List<String> slotNames = ['root', 'determinate', 'arc', 'arrow', 'indeterminate'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftMaterialProgressRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftMaterialProgressRecipeStyle(
      root: s[0], determinate: s[1], arc: s[2], arrow: s[3], indeterminate: s[4]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2759, 2748, 2470, 2862],
    [2921, 1485, 1497, 2338, 2442, 1253],
    [1510, 2799, 730],
    [1509],
    [1510, 2799, 731],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4],
  ];
}
