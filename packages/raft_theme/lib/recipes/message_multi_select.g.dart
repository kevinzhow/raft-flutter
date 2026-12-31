// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageMultiSelect`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftMessageMultiSelectRecipe].
class RaftMessageMultiSelectRecipeStyle {
  const RaftMessageMultiSelectRecipeStyle({required this.root, required this.checkbox});
  final RaftSlotStyle root, checkbox;
  Map<String, RaftSlotStyle> get slots => {'root': root, 'checkbox': checkbox};
}

/// raft-ui recipe `messageMultiSelect` (`dist/components/message-item/message-multi-select.recipe.mjs`, index.mjs:14704).
///
/// Used by: MessageMultiSelect, MessageMultiSelectCheckbox.
abstract final class RaftMessageMultiSelectRecipe {
  static const String recipeName = 'messageMultiSelect';
  static const List<String> slotNames = ['root', 'checkbox'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftMessageMultiSelectRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftMessageMultiSelectRecipeStyle(root: s[0], checkbox: s[1]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1522, 2292, 2314, 1523, 1527],
    [2734, 1269, 1358, 1946, 1947, 2350, 2711],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1],
  ];
}
