// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `panelSplitActionMenu`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftPanelSplitActionMenuRecipe].
class RaftPanelSplitActionMenuRecipeStyle {
  const RaftPanelSplitActionMenuRecipeStyle({required this.base});
  final RaftSlotStyle base;
  Map<String, RaftSlotStyle> get slots => {'base': base};
}

/// raft-ui recipe `panelSplitActionMenu` (`dist/components/panel/panel-split-action.recipe.mjs`, index.mjs:29267).
///
/// Used by: PanelSplitActionMenu.
abstract final class RaftPanelSplitActionMenuRecipe {
  static const String recipeName = 'panelSplitActionMenu';
  static const List<String> slotNames = ['base'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftPanelSplitActionMenuRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftPanelSplitActionMenuRecipeStyle(base: s[0]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2672, 2027, 2748, 2049, 2054, 2470, 1579, 2809, 2464, 374, 378, 1773, 2692, 1005, 1027, 2648, 2280, 770, 749, 2850, 1562, 571, 2981, 1478, 1482, 1589, 2844, 1572, 1467, 1481, 1474, 2726, 843, 842, 846, 844, 845, 841, 2448, 2572, 2314, 2709, 2633, 2954, 2287, 2276, 2242, 803, 784, 2218, 1565, 691, 690, 941, 1727, 1940, 739, 1390, 383],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0],
  ];
}
