// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `checkbox`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftCheckboxRecipe].
class RaftCheckboxRecipeStyle {
  const RaftCheckboxRecipeStyle({required this.root, required this.indicator});
  final RaftSlotStyle root, indicator;
  Map<String, RaftSlotStyle> get slots => {'root': root, 'indicator': indicator};
}

/// raft-ui recipe `checkbox` (`dist/components/checkbox/checkbox.mjs`, index.mjs:5202).
///
/// Used by: Checkbox.
abstract final class RaftCheckboxRecipe {
  static const String recipeName = 'checkbox';
  static const List<String> slotNames = ['root', 'indicator'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftCheckboxRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftCheckboxRecipeStyle(root: s[0], indicator: s[1]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2665, 2023, 2762, 2741, 2896, 2045, 2050, 2460, 2704, 1558, 1281, 766, 754, 757, 772, 2540, 721, 719],
    [2569],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1],
  ];
}
