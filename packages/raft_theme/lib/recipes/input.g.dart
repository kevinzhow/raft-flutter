// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `input`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftInputRecipe].
class RaftInputRecipeStyle {
  const RaftInputRecipeStyle({required this.root});
  final RaftSlotStyle root;
  Map<String, RaftSlotStyle> get slots => {'root': root};
}

/// raft-ui recipe `input` (`dist/components/input/input.recipe.mjs`, index.mjs:9216).
///
/// Used by: Input.
abstract final class RaftInputRecipe {
  static const String recipeName = 'input';
  static const List<String> slotNames = ['root'];
  static const List<RaftRecipeAxis> axes = [];
  static const List<RaftRecipePackBinding> _packBindings = [
    RaftRecipePackBinding('root', 'border-top-left-radius', RaftRecipeTokenKind.number, 'radius.control'),
    RaftRecipePackBinding('root', 'border-top-right-radius', RaftRecipeTokenKind.number, 'radius.control'),
    RaftRecipePackBinding('root', 'border-bottom-left-radius', RaftRecipeTokenKind.number, 'radius.control'),
    RaftRecipePackBinding('root', 'border-bottom-right-radius', RaftRecipeTokenKind.number, 'radius.control'),
  ];

  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos, bindings: _packBindings);

  static RaftInputRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftInputRecipeStyle(root: s[0]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1816, 2970, 2632, 2641, 1571, 2841, 1570, 2460, 2686, 1001, 1012, 969, 2843, 2529, 2737, 2915, 1487, 1493, 1558, 1360, 1467, 1464, 1461, 1477, 1473],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0],
  ];
}
