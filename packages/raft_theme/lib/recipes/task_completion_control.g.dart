// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `taskCompletionControl`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftTaskCompletionControlRecipe].
class RaftTaskCompletionControlRecipeStyle {
  const RaftTaskCompletionControlRecipeStyle({required this.root, required this.indicator});
  final RaftSlotStyle root, indicator;
  Map<String, RaftSlotStyle> get slots => {'root': root, 'indicator': indicator};
}

/// raft-ui recipe `taskCompletionControl` (`dist/components/task-completion-control/task-completion-control.mjs`, index.mjs:31303).
///
/// Used by: TaskCompletionControl.
abstract final class RaftTaskCompletionControlRecipe {
  static const String recipeName = 'taskCompletionControl';
  static const List<String> slotNames = ['root', 'indicator'];
  static const List<RaftRecipeAxis> axes = [RaftRecipeAxis('preview', ['true', 'false'], null, true)];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftTaskCompletionControlRecipeStyle resolve({
    bool? preview, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([preview?.toString()], states, tokens);
    return RaftTaskCompletionControlRecipeStyle(root: s[0], indicator: s[1]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    _classPrefix0,
    [2418],
    [..._classPrefix0, 1833],
    [2418, 1642],
  ];
  static const List<int> _classPrefix0 = [2511, 1908, 2600, 2579, 2732, 1926, 1931, 2322, 1008, 2543, 1219, 729, 707, 735, 2392, 1481];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1], [2, 3], [0, 1],
  ];
}
