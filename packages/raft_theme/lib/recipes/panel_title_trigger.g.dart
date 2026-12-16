// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `panelTitleTrigger`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftPanelTitleTriggerRecipe].
class RaftPanelTitleTriggerRecipeStyle {
  const RaftPanelTitleTriggerRecipeStyle({required this.base});
  final RaftSlotStyle base;
  Map<String, RaftSlotStyle> get slots => {'base': base};
}

/// raft-ui recipe `panelTitleTrigger` (`dist/components/panel/panel-title-trigger.recipe.mjs`, index.mjs:29327).
///
/// Used by: PanelTitleTrigger.
abstract final class RaftPanelTitleTriggerRecipe {
  static const String recipeName = 'panelTitleTrigger';
  static const List<String> slotNames = ['base'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftPanelTitleTriggerRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftPanelTitleTriggerRecipeStyle(base: s[0]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2665, 2023, 2967, 2045, 2466, 1575, 2802, 2460, 372, 376, 1769, 2685, 1023, 993, 2641, 766, 745, 2843, 1936, 735, 1558, 569, 2974, 1474, 1478, 1568, 1463, 1477, 1470, 2719, 839, 838, 842, 840, 841, 837, 2444, 2170, 2310, 2740, 2054, 1584, 2854, 628, 2213, 1000, 2625, 2275, 187, 2121, 2113, 2112, 1386, 380, 388],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0],
  ];
}
