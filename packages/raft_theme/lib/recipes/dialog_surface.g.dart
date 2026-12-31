// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `dialogSurface`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftDialogSurfaceRecipe].
class RaftDialogSurfaceRecipeStyle {
  const RaftDialogSurfaceRecipeStyle({required this.root});
  final RaftSlotStyle root;
  Map<String, RaftSlotStyle> get slots => {'root': root};
}

/// raft-ui recipe `dialogSurface` (`dist/components/dialog/dialog.mjs`, index.mjs:2953).
///
/// Used by: DialogSurface.
abstract final class RaftDialogSurfaceRecipe {
  static const String recipeName = 'dialogSurface';
  static const List<String> slotNames = ['root'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftDialogSurfaceRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftDialogSurfaceRecipeStyle(root: s[0]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1522, 2314, 1527, 2464, 2468, 2704, 977, 2850, 2743, 2684, 2688],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0],
  ];
}
