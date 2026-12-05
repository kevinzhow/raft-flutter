// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `webMenuAction`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftWebMenuActionRecipe].
class RaftWebMenuActionRecipeStyle {
  const RaftWebMenuActionRecipeStyle({required this.root});
  final RaftSlotStyle root;
  Map<String, RaftSlotStyle> get slots => {'root': root};
}

/// raft-ui recipe `webMenuAction` (`Web src/components/ui/MenuItem.tsx sha256:7aba281f05e38de1ef6a2c885e625f8d242b2aeb5459af12c251e909d9062875`, index.mjs:1).
///
/// Used by: MenuItem.
abstract final class RaftWebMenuActionRecipe {
  static const String recipeName = 'webMenuAction';
  static const List<String> slotNames = ['root'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftWebMenuActionRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftWebMenuActionRecipeStyle(root: s[0]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1442, 2185, 2797, 1926, 1509, 2538, 2478, 2508, 2694, 616, 620, 1498, 2669, 1495, 2679, 2322, 1423, 1422, 349, 324, 325, 1393, 1403, 1383],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0],
  ];
}
