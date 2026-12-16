// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `panelToggleAction`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftPanelToggleActionRecipe].
class RaftPanelToggleActionRecipeStyle {
  const RaftPanelToggleActionRecipeStyle({required this.base});
  final RaftSlotStyle base;
  Map<String, RaftSlotStyle> get slots => {'base': base};
}

/// raft-ui recipe `panelToggleAction` (`dist/components/panel/panel-action.recipe.mjs`, index.mjs:2516).
///
/// Used by: PanelSplitActionToggle, PanelToggleAction.
abstract final class RaftPanelToggleActionRecipe {
  static const String recipeName = 'panelToggleAction';
  static const List<String> slotNames = ['base'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftPanelToggleActionRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftPanelToggleActionRecipeStyle(base: s[0]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2665, 2023, 2967, 2741, 2045, 2050, 2466, 1575, 2802, 2460, 372, 376, 1769, 2308, 2685, 1001, 1023, 993, 2641, 2630, 2276, 766, 745, 2843, 1936, 735, 1558, 377, 569, 1286, 1289, 1585, 2837, 1568, 1279, 1288, 1285, 2719, 1398, 1397, 1403, 1401, 1402, 1395],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0],
  ];
}
