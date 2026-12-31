// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `saveStatus`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftSaveStatusRecipe].
class RaftSaveStatusRecipeStyle {
  const RaftSaveStatusRecipeStyle({required this.root, required this.error});
  final RaftSlotStyle root, error;
  Map<String, RaftSlotStyle> get slots => {'root': root, 'error': error};
}

/// raft-ui recipe `saveStatus` (`dist/components/save-status/save-status.mjs`, index.mjs:33570).
///
/// Used by: SaveStatus, SaveStatusError.
abstract final class RaftSaveStatusRecipe {
  static const String recipeName = 'saveStatus';
  static const List<String> slotNames = ['root', 'error'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftSaveStatusRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftSaveStatusRecipeStyle(root: s[0], error: s[1]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1001, 2314, 1499, 2348, 681, 684, 2849],
    [1001, 2986, 2846],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1],
  ];
}
