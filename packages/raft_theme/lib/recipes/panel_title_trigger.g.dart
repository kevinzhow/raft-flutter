// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `panelTitleTrigger`.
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

/// raft-ui recipe `panelTitleTrigger` (`dist/components/panel/panel-title-trigger.recipe.mjs`, index.mjs:28520).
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
    [2511, 1908, 2794, 1926, 2328, 1498, 2639, 2563, 2322, 345, 349, 1680, 2530, 975, 945, 2488, 729, 710, 2679, 1841, 702, 1481, 543, 2801, 1400, 1404, 1491, 1389, 1403, 1396, 800, 799, 803, 801, 802, 798, 2046, 2188, 2578, 1935, 1506, 2690, 596, 2088, 952, 2472, 2153, 174, 2002, 1994, 1993, 1317, 353, 361],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0],
  ];
}
