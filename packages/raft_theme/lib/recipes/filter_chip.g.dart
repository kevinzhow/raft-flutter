// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `filterChip`.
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

/// raft-ui recipe `filterChip` (`dist/components/filter-chip/filter-chip.mjs`, index.mjs:31165).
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
    [2027, 1824, 2314, 2747, 2049, 1589, 2703, 969, 2585, 2520, 1579, 2844, 1580, 2850, 374, 378, 354, 358],
    [2314, 2927],
    [2672, 2047, 2027, 1826, 2314, 2049, 190, 1589, 2703, 2606, 2510, 1062, 2726, 2464, 1579, 2844, 1580, 2850, 866, 894, 931, 914, 884, 1935, 735, 839, 1541, 1542, 374, 378, 354, 358, 349, 350, 2550, 2553, 2542, 2552],
    [2027, 2748, 2049, 2054, 2464, 2711, 2852, 1940, 739, 1544, 1545, 382, 2672, 2770, 770, 776, 2543, 2547, 2548],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3],
  ];
}
