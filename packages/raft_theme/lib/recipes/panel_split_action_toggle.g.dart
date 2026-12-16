// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `panelSplitActionToggle`.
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

/// raft-ui recipe `panelSplitActionToggle` (`dist/components/panel/panel-split-action.recipe.mjs`, index.mjs:29258).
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
    [2665, 2023, 2967, 2741, 2045, 2050, 2466, 1575, 2802, 2460, 372, 376, 1769, 2308, 2685, 1001, 1023, 2641, 2630, 2276, 766, 745, 2843, 1558, 377, 569, 1286, 1289, 1585, 2837, 1568, 1279, 1288, 1285, 2719, 1398, 1397, 1403, 1401, 1402, 1395, 2568, 2698, 773, 1561, 843, 1404, 936, 1723, 1936, 735],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0],
  ];
}
