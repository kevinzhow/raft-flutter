// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `tasksPanel`.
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

/// raft-ui recipe `tasksPanel` (`dist/components/tasks/tasks-panel.recipe.mjs`, index.mjs:25108).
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
    [200, 1442, 2166, 2188, 1443, 1446, 922, 2679],
    [1532, 2579, 1538, 1926, 1508, 249, 250, 251, 252, 2184, 954, 966, 922, 2471, 2507, 2080, 216],
    [1442, 1450, 1926, 1508],
    [999, 2553, 1934, 1442, 1450, 1926, 1508],
    [994, 2554, 2188, 2300, 2301, 253, 1442, 1450, 1926, 1508],
    [1000, 2553, 1933, 1442, 1450, 1926, 1508],
    [1908, 1926, 476, 473, 326, 1728, 1507, 2540, 2478, 945, 1912, 1916, 1498, 2678, 1499, 2684, 2801],
    [2166, 1443, 2340, 2357, 922, 2471, 216],
    [1442, 1730, 1446, 1926, 1931],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8],
  ];
}
