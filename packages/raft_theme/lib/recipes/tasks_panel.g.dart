// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `tasksPanel`.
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

/// raft-ui recipe `tasksPanel` (`dist/components/tasks/tasks-panel.recipe.mjs`, index.mjs:25548).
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
    [217, 1518, 2288, 2310, 1519, 1523, 968, 2843],
    [1611, 2741, 1618, 2045, 1586, 273, 274, 275, 276, 2306, 1002, 1014, 968, 2624, 2660, 52, 2205, 240],
    [1518, 1527, 2045, 1586],
    [1047, 2709, 2053, 1518, 1527, 2045, 1586],
    [1042, 2710, 2310, 2432, 2433, 277, 1518, 1527, 2045, 1586],
    [1048, 2709, 2052, 1518, 1527, 2045, 1586],
    [2023, 2045, 502, 499, 351, 1820, 1585, 2696, 2631, 993, 2029, 2034, 1575, 2842, 1576, 2848, 2974],
    [2288, 1519, 2480, 2497, 968, 2624, 240],
    [1518, 1822, 1523, 2045, 2050],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8],
  ];
}
