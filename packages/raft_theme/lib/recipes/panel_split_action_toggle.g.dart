// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `panelSplitActionToggle`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftPanelSplitActionToggleRecipe].
class RaftPanelSplitActionToggleRecipeStyle {
  const RaftPanelSplitActionToggleRecipeStyle({required this.base});
  final RaftSlotStyle base;
  Map<String, RaftSlotStyle> get slots => {'base': base};
}

/// raft-ui recipe `panelSplitActionToggle` (`dist/components/panel/panel-split-action.recipe.mjs`, index.mjs:29263).
///
/// Used by: PanelSplitActionToggle.
abstract final class RaftPanelSplitActionToggleRecipe {
  static const String recipeName = 'panelSplitActionToggle';
  static const List<String> slotNames = ['base'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftPanelSplitActionToggleRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftPanelSplitActionToggleRecipeStyle(base: s[0]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2672, 2027, 2974, 2748, 2049, 2054, 2470, 1579, 2809, 2464, 374, 378, 1773, 2312, 2692, 1005, 1027, 2648, 2637, 2280, 770, 749, 2850, 1562, 379, 571, 1290, 1293, 1589, 2844, 1572, 1283, 1292, 1289, 2726, 1402, 1401, 1407, 1405, 1406, 1399, 2572, 2705, 777, 1565, 847, 1408, 940, 1727, 1940, 739],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0],
  ];
}
