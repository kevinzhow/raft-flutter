// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `filterChipRow`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftFilterChipRowRecipe].
class RaftFilterChipRowRecipeStyle {
  const RaftFilterChipRowRecipeStyle({
    required this.root, required this.strip, required this.stripContent, required this.end});
  final RaftSlotStyle root, strip, stripContent, end;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'strip': strip, 'stripContent': stripContent, 'end': end};
}

/// raft-ui recipe `filterChipRow` (`dist/components/filter-chip/filter-chip.mjs`, index.mjs:31228).
///
/// Used by: FilterChipRow.
abstract final class RaftFilterChipRowRecipe {
  static const String recipeName = 'filterChipRow';
  static const List<String> slotNames = ['root', 'strip', 'stripContent', 'end'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftFilterChipRowRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftFilterChipRowRecipeStyle(root: s[0], strip: s[1], stripContent: s[2], end: s[3]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1518, 2310, 2045, 1586],
    [2310, 1519, 2084, 194],
    [1518, 2971, 2045, 1586, 2642, 173, 164],
    [1518, 2741, 2045],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3],
  ];
}
