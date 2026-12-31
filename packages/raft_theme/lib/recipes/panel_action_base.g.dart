// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `panelActionBase`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftPanelActionBaseRecipe].
class RaftPanelActionBaseRecipeStyle {
  const RaftPanelActionBaseRecipeStyle({required this.base});
  final RaftSlotStyle base;
  Map<String, RaftSlotStyle> get slots => {'base': base};
}

/// raft-ui recipe `panelActionBase` (`dist/components/panel/panel-action.recipe.mjs`, index.mjs:2491).
///
/// Used by: PanelAction, PanelSplitActionMain, PanelSplitActionMenu, PanelSplitActionToggle, PanelTitleTrigger, PanelToggleAction.
abstract final class RaftPanelActionBaseRecipe {
  static const String recipeName = 'panelActionBase';
  static const List<String> slotNames = ['base'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftPanelActionBaseRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftPanelActionBaseRecipeStyle(base: s[0]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2672, 2027, 2974, 2748, 2049, 2054, 2470, 1579, 2071, 2809, 2726, 2464, 374, 378, 1773, 2312, 2692, 1005, 1027, 997, 2648, 2637, 2280, 770, 749, 2850, 1940, 739, 1562, 379, 571],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0],
  ];
}
