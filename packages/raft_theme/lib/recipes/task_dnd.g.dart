// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `taskDnd`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftTaskDndRecipe].
class RaftTaskDndRecipeStyle {
  const RaftTaskDndRecipeStyle({required this.draggable, required this.overlay, required this.placeholder});
  final RaftSlotStyle draggable, overlay, placeholder;
  Map<String, RaftSlotStyle> get slots => {
    'draggable': draggable, 'overlay': overlay, 'placeholder': placeholder};
}

/// raft-ui recipe `taskDnd` (`dist/components/task-dnd/task-dnd.recipe.mjs`, index.mjs:23051).
///
/// Used by: TaskDragOverlay, TaskDraggable, TaskDropPlaceholder.
abstract final class RaftTaskDndRecipe {
  static const String recipeName = 'taskDnd';
  static const List<String> slotNames = ['draggable', 'overlay', 'placeholder'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftTaskDndRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftTaskDndRecipeStyle(draggable: s[0], overlay: s[1], placeholder: s[2]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1764, 2665, 2043, 1056, 2896, 2719, 639, 737, 2460, 1081, 1080, 1072, 1077, 2695, 1558],
    [1763, 2569, 2782, 2692],
    [1925, 2970, 2741, 1782, 2695, 1084],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2],
  ];
}
