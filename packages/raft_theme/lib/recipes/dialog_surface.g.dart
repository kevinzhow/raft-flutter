// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `dialogSurface`.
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

/// raft-ui recipe `dialogSurface` (`dist/components/dialog/dialog.mjs`, index.mjs:2860).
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
    [1442, 2188, 1446, 2322, 2326, 2541, 927, 2679, 2576, 2522, 2526],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0],
  ];
}
