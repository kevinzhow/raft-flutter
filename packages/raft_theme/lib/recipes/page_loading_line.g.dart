// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `pageLoadingLine`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftPageLoadingLineRecipe].
class RaftPageLoadingLineRecipeStyle {
  const RaftPageLoadingLineRecipeStyle({required this.root, required this.fill});
  final RaftSlotStyle root, fill;
  Map<String, RaftSlotStyle> get slots => {'root': root, 'fill': fill};
}

/// raft-ui recipe `pageLoadingLine` (`dist/components/page-loading-line/page-loading-line.mjs`, index.mjs:33785).
///
/// Used by: PageLoadingLine.
abstract final class RaftPageLoadingLineRecipe {
  static const String recipeName = 'pageLoadingLine';
  static const List<String> slotNames = ['root', 'fill'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftPageLoadingLineRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftPageLoadingLineRecipeStyle(root: s[0], fill: s[1]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2573, 733, 2041, 179, 1790, 2921, 1486, 1496, 2338, 1312],
    [1001, 1826, 968, 2920, 1486, 1497, 2338],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1],
  ];
}
