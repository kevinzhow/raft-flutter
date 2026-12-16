// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `taskBoardColumn`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftTaskBoardColumnRecipe].
class RaftTaskBoardColumnRecipeStyle {
  const RaftTaskBoardColumnRecipeStyle({
    required this.root, required this.trigger, required this.heading, required this.badge,
    required this.count, required this.chevron, required this.panel, required this.items, required this.empty,
    required this.emptyIdle, required this.emptyAllowed, required this.emptyBlocked});
  final RaftSlotStyle
    root, trigger, heading, badge, count, chevron, panel, items, empty, emptyIdle, emptyAllowed, emptyBlocked;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'trigger': trigger, 'heading': heading, 'badge': badge, 'count': count, 'chevron': chevron,
    'panel': panel, 'items': items, 'empty': empty, 'emptyIdle': emptyIdle, 'emptyAllowed': emptyAllowed,
    'emptyBlocked': emptyBlocked};
}

/// raft-ui recipe `taskBoardColumn` (`dist/components/task-board/task-board-column.recipe.mjs`, index.mjs:22642).
///
/// Used by: TaskBoardColumn, TaskBoardColumnBadge, TaskBoardColumnChevron, TaskBoardColumnCount, TaskBoardColumnEmpty, TaskBoardColumnEmptyAllowed, TaskBoardColumnEmptyBlocked, TaskBoardColumnEmptyIdle, TaskBoardColumnHeading, TaskBoardColumnItems, TaskBoardColumnPanel, TaskBoardColumnTrigger.
abstract final class RaftTaskBoardColumnRecipe {
  static const String recipeName = 'taskBoardColumn';
  static const List<String> slotNames = [
    'root', 'trigger', 'heading', 'badge', 'count', 'chevron', 'panel', 'items', 'empty', 'emptyIdle',
    'emptyAllowed', 'emptyBlocked'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftTaskBoardColumnRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftTaskBoardColumnRecipeStyle(
      root: s[0], trigger: s[1], heading: s[2], badge: s[3], count: s[4], chevron: s[5], panel: s[6],
      items: s[7], empty: s[8], emptyIdle: s[9], emptyAllowed: s[10], emptyBlocked: s[11]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1627, 1518, 2741, 2727, 1523, 2955, 1767, 2695, 2475, 1082, 1083],
    [1627, 1518, 2970, 2896, 2045, 2049, 2858, 2460, 2302, 1586, 2696, 1575, 2842, 1568, 2848, 1378, 1558],
    [1518, 2310, 2045, 1586],
    [2023, 2045, 1586, 2475, 1575, 2842, 1568, 2848, 376],
    [1573, 2861, 1574, 2845],
    [2023, 2741, 204, 2045, 2916, 502, 1703, 2334, 2845, 1726],
    [1299],
    [1518, 1523, 1586],
    [2632, 1635, 1518, 2292, 2045, 2050, 2648, 2695, 999, 1005, 1014, 2836, 2842, 2845, 1638],
    [1635, 1637],
    [1925, 1634],
    [1925, 1636],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
  ];
}
