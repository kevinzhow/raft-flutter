// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `panelTitleTrigger`.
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

/// raft-ui recipe `panelTitleTrigger` (`dist/components/panel/panel-title-trigger.recipe.mjs`, index.mjs:29332).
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
    [2672, 2027, 2974, 2049, 2470, 1579, 2809, 2464, 374, 378, 1773, 2692, 1027, 997, 2648, 770, 749, 2850, 1940, 739, 1562, 571, 2981, 1478, 1482, 1572, 1467, 1481, 1474, 2726, 843, 842, 846, 844, 845, 841, 2448, 2174, 2314, 2747, 2058, 1588, 2861, 630, 2217, 1004, 2632, 2279, 188, 2125, 2117, 2116, 1390, 382, 390],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0],
  ];
}
