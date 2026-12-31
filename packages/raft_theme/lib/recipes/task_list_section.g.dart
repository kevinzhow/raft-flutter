// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `taskListSection`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftTaskListSectionRecipe].
class RaftTaskListSectionRecipeStyle {
  const RaftTaskListSectionRecipeStyle({
    required this.root, required this.trigger, required this.heading, required this.badge,
    required this.count, required this.chevron, required this.panel, required this.items, required this.empty});
  final RaftSlotStyle root, trigger, heading, badge, count, chevron, panel, items, empty;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'trigger': trigger, 'heading': heading, 'badge': badge, 'count': count, 'chevron': chevron,
    'panel': panel, 'items': items, 'empty': empty};
}

/// raft-ui recipe `taskListSection` (`dist/components/task-list/task-list-section.recipe.mjs`, index.mjs:23394).
///
/// Used by: TaskSection, TaskSectionBadge, TaskSectionChevron, TaskSectionCount, TaskSectionEmpty, TaskSectionHeading, TaskSectionItems, TaskSectionPanel, TaskSectionTrigger.
abstract final class RaftTaskListSectionRecipe {
  static const String recipeName = 'taskListSection';
  static const List<String> slotNames = [
    'root', 'trigger', 'heading', 'badge', 'count', 'chevron', 'panel', 'items', 'empty'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftTaskListSectionRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftTaskListSectionRecipeStyle(
      root: s[0], trigger: s[1], heading: s[2], badge: s[3], count: s[4], chevron: s[5], panel: s[6],
      items: s[7], empty: s[8]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2795],
    [1631, 1522, 2977, 2903, 2049, 2865, 2464, 1470, 2306, 2058, 1590, 2703, 1579, 2849, 1572, 2852, 1562],
    [1522, 2314, 2049, 1590],
    [2027, 2049, 1590, 2479, 1579, 2849, 1572, 2852, 378],
    [1577, 2868, 1578, 2852],
    [2027, 2748, 205, 2049, 2923, 504, 1707, 2338, 199, 2852, 1730],
    [1303],
    [2639, 1522, 2296, 2049, 2054, 2655, 2702, 1003, 1009, 1018, 2843, 2849, 2852],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 0, 7],
  ];
}
