// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `tasksPanel`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftTasksPanelRecipe].
class RaftTasksPanelRecipeStyle {
  const RaftTasksPanelRecipeStyle({
    required this.root, required this.toolbar, required this.toolbarGroup, required this.toolbarNewTask,
    required this.toolbarFilters, required this.toolbarView, required this.toolbarLabel,
    required this.viewport, required this.empty});
  final RaftSlotStyle
    root, toolbar, toolbarGroup, toolbarNewTask, toolbarFilters, toolbarView, toolbarLabel, viewport, empty;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'toolbar': toolbar, 'toolbarGroup': toolbarGroup, 'toolbarNewTask': toolbarNewTask,
    'toolbarFilters': toolbarFilters, 'toolbarView': toolbarView, 'toolbarLabel': toolbarLabel,
    'viewport': viewport, 'empty': empty};
}

/// raft-ui recipe `tasksPanel` (`dist/components/tasks/tasks-panel.recipe.mjs`, index.mjs:25553).
///
/// Used by: TasksPanelEmpty, TasksPanelRoot, TasksPanelToolbar, TasksPanelToolbarFilters, TasksPanelToolbarGroup, TasksPanelToolbarLabel, TasksPanelToolbarNewTask, TasksPanelToolbarView, TasksPanelViewport.
abstract final class RaftTasksPanelRecipe {
  static const String recipeName = 'tasksPanel';
  static const List<String> slotNames = [
    'root', 'toolbar', 'toolbarGroup', 'toolbarNewTask', 'toolbarFilters', 'toolbarView', 'toolbarLabel',
    'viewport', 'empty'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftTasksPanelRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftTasksPanelRecipeStyle(
      root: s[0], toolbar: s[1], toolbarGroup: s[2], toolbarNewTask: s[3], toolbarFilters: s[4],
      toolbarView: s[5], toolbarLabel: s[6], viewport: s[7], empty: s[8]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [218, 1522, 2292, 2314, 1523, 1527, 972, 2850],
    [1615, 2748, 1622, 2049, 1590, 274, 275, 276, 277, 2310, 1006, 1018, 972, 2631, 2667, 52, 2209, 241],
    [1522, 1531, 2049, 1590],
    [1051, 2716, 2057, 1522, 1531, 2049, 1590],
    [1046, 2717, 2314, 2436, 2437, 278, 1522, 1531, 2049, 1590],
    [1052, 2716, 2056, 1522, 1531, 2049, 1590],
    [2027, 2049, 504, 501, 353, 1824, 1589, 2703, 2638, 997, 2033, 2038, 1579, 2849, 1580, 2855, 2981],
    [2292, 1523, 2484, 2501, 972, 2631, 241],
    [1522, 1826, 1527, 2049, 2054],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8],
  ];
}
