// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `coachMark`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftCoachMarkRecipe].
class RaftCoachMarkRecipeStyle {
  const RaftCoachMarkRecipeStyle({
    required this.content, required this.action, required this.actions, required this.count});
  final RaftSlotStyle content, action, actions, count;
  Map<String, RaftSlotStyle> get slots => {
    'content': content, 'action': action, 'actions': actions, 'count': count};
}

/// raft-ui recipe `coachMark` (`dist/components/coach-mark/coach-mark.mjs`, index.mjs:28211).
///
/// Used by: CoachMarkAction, CoachMarkActions, CoachMarkContent, CoachMarkCount.
abstract final class RaftCoachMarkRecipe {
  static const String recipeName = 'coachMark';
  static const List<String> slotNames = ['content', 'action', 'actions', 'count'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftCoachMarkRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftCoachMarkRecipeStyle(content: s[0], action: s[1], actions: s[2], count: s[3]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2511, 2785, 2188, 2016, 2328],
    [1442, 2481, 2352],
    [1442, 1926, 1508, 2481, 2353],
    [2162, 1496, 2697, 1497, 2639, 2681],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3],
  ];
}
