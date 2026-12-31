// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `input`.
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
    [1820, 2977, 2639, 2648, 1575, 2848, 1574, 2464, 2693, 1005, 1016, 973, 2850, 2533, 2744, 2922, 1491, 1497, 1562, 1364, 1471, 1468, 1465, 1481, 1477],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0],
  ];
}
