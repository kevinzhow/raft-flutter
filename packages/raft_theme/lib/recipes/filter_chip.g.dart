// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `filterChip`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftFilterChipRecipe].
class RaftFilterChipRecipeStyle {
  const RaftFilterChipRecipeStyle({
    required this.root, required this.label, required this.trigger, required this.remove});
  final RaftSlotStyle root, label, trigger, remove;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'label': label, 'trigger': trigger, 'remove': remove};
}

/// raft-ui recipe `filterChip` (`dist/components/filter-chip/filter-chip.mjs`, index.mjs:31160).
///
/// Used by: FilterChip, FilterChipLabel, FilterChipRemove, FilterChipTrigger.
abstract final class RaftFilterChipRecipe {
  static const String recipeName = 'filterChip';
  static const List<String> slotNames = ['root', 'label', 'trigger', 'remove'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftFilterChipRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftFilterChipRecipeStyle(root: s[0], label: s[1], trigger: s[2], remove: s[3]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2023, 1820, 2310, 2740, 2045, 1585, 2696, 965, 2578, 2516, 1575, 2837, 1576, 2843, 372, 376, 352, 356],
    [2310, 2920],
    [2665, 2043, 2023, 1822, 2310, 2045, 189, 1585, 2696, 2599, 2506, 1058, 2719, 2460, 1575, 2837, 1576, 2843, 862, 890, 927, 910, 880, 1931, 731, 835, 1537, 1538, 372, 376, 352, 356, 347, 348, 2546, 2549, 2538, 2548],
    [2023, 2741, 2045, 2050, 2460, 2704, 2845, 1936, 735, 1540, 1541, 380, 2665, 2763, 766, 772, 2539, 2543, 2544],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3],
  ];
}
