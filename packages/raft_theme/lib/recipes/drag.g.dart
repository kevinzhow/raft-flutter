// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `drag`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftDragRecipe].
class RaftDragRecipeStyle {
  const RaftDragRecipeStyle({required this.lift, required this.placeholder, required this.hint});
  final RaftSlotStyle lift, placeholder, hint;
  Map<String, RaftSlotStyle> get slots => {'lift': lift, 'placeholder': placeholder, 'hint': hint};
}

/// raft-ui recipe `drag` (`dist/components/drag/drag.recipe.mjs`, index.mjs:19035).
///
/// Used by: DragLift, DragRefusalHint, DropPlaceholder, TaskDropPlaceholder.
abstract final class RaftDragRecipe {
  static const String recipeName = 'drag';
  static const List<String> slotNames = ['lift', 'placeholder', 'hint'];
  static const List<RaftRecipeAxis> axes = [RaftRecipeAxis('opaque', ['true', 'false'], null, true)];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftDragRecipeStyle resolve({
    bool? opaque, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([opaque?.toString()], states, tokens);
    return RaftDragRecipeStyle(lift: s[0], placeholder: s[1], hint: s[2]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2569, 2782, 2696, 973, 2736, 2677, 2681],
    [2569, 1034, 2696, 1001, 1005, 1015, 954],
    [2569, 1517, 2886, 2070, 2989, 2146, 2694, 2630, 2643, 1575, 2834, 972, 2850, 2736, 2677, 2681, 2723],
    [2569, 1034, 2696, 1001, 1005, 1015, 968, 2472],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2], [0, 3, 2], [0, 1, 2],
  ];
}
