// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `taskListSection`.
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

/// raft-ui recipe `taskListSection` (`dist/components/task-list/task-list-section.recipe.mjs`, index.mjs:23389).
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
    [2788],
    [1627, 1518, 2970, 2896, 2045, 2858, 2460, 1466, 2302, 2054, 1586, 2696, 1575, 2842, 1568, 2845, 1558],
    [1518, 2310, 2045, 1586],
    [2023, 2045, 1586, 2475, 1575, 2842, 1568, 2845, 376],
    [1573, 2861, 1574, 2845],
    [2023, 2741, 204, 2045, 2916, 502, 1703, 2334, 198, 2845, 1726],
    [1299],
    [2632, 1518, 2292, 2045, 2050, 2648, 2695, 999, 1005, 1014, 2836, 2842, 2845],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 0, 7],
  ];
}
