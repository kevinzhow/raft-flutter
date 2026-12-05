// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `taskStatusStrong`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `status` axis of `taskStatusStrong`; `css` is the value as written in the raft-ui source.
enum RaftTaskStatusStrongRecipeStatus {
    backlog('backlog'), todo('todo'), inProgress('in-progress'), inReview('in-review'), done('done'),
    closed('closed');
  const RaftTaskStatusStrongRecipeStatus(this.css); final String css;
}

/// Resolved slots of [RaftTaskStatusStrongRecipe].
class RaftTaskStatusStrongRecipeStyle {
  const RaftTaskStatusStrongRecipeStyle({required this.base});
  final RaftSlotStyle base;
  Map<String, RaftSlotStyle> get slots => {'base': base};
}

/// raft-ui recipe `taskStatusStrong` (`dist/components/tasks/task-status.recipe.mjs`, index.mjs:22448).
abstract final class RaftTaskStatusStrongRecipe {
  static const String recipeName = 'taskStatusStrong';
  static const List<String> slotNames = ['base'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('status', ['backlog', 'todo', 'in-progress', 'in-review', 'done', 'closed'], null, true)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftTaskStatusStrongRecipeStyle resolve({
    RaftTaskStatusStrongRecipeStatus? status, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([status?.css], states, tokens);
    return RaftTaskStatusStrongRecipeStyle(base: s[0]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [],
    [2679],
    [2710],
    [2708],
    [2709],
    [2707],
    [2706],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0], [1], [2], [3], [4], [5], [6],
  ];
}
