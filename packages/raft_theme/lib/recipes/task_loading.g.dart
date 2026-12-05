// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `taskLoading`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftTaskLoadingRecipe].
class RaftTaskLoadingRecipeStyle {
  const RaftTaskLoadingRecipeStyle({required this.list, required this.row});
  final RaftSlotStyle list, row;
  Map<String, RaftSlotStyle> get slots => {'list': list, 'row': row};
}

/// raft-ui recipe `taskLoading` (`dist/components/tasks/task-loading.recipe.mjs`, index.mjs:25254).
///
/// Used by: TaskLoadingList, TaskLoadingRow.
abstract final class RaftTaskLoadingRecipe {
  static const String recipeName = 'taskLoading';
  static const List<String> slotNames = ['list', 'row'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftTaskLoadingRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftTaskLoadingRecipeStyle(list: s[0], row: s[1]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1442, 1446, 1508],
    [1442, 2188, 1446, 2339, 1508, 2539, 951, 965, 923, 2577],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1],
  ];
}
