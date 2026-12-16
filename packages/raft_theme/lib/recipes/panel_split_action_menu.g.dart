// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `panelSplitActionMenu`.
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

/// raft-ui recipe `panelSplitActionMenu` (`dist/components/panel/panel-split-action.recipe.mjs`, index.mjs:29262).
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
    [2665, 2023, 2741, 2045, 2050, 2466, 1575, 2802, 2460, 372, 376, 1769, 2685, 1001, 1023, 2641, 2276, 766, 745, 2843, 1558, 569, 2974, 1474, 1478, 1585, 2837, 1568, 1463, 1477, 1470, 2719, 839, 838, 842, 840, 841, 837, 2444, 2568, 2310, 2702, 2626, 2947, 2283, 2272, 2238, 799, 780, 2214, 1561, 687, 686, 937, 1723, 1936, 735, 1386, 381],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0],
  ];
}
