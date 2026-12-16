// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `textareaScrollAreaVariants`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftTextareaScrollAreaRecipe].
class RaftTextareaScrollAreaRecipeStyle {
  const RaftTextareaScrollAreaRecipeStyle({required this.wrapper, required this.textarea});
  final RaftSlotStyle wrapper, textarea;
  Map<String, RaftSlotStyle> get slots => {'wrapper': wrapper, 'textarea': textarea};
}

/// raft-ui recipe `textareaScrollAreaVariants` (`dist/components/textarea/textarea.mjs`, index.mjs:12651).
abstract final class RaftTextareaScrollAreaRecipe {
  static const String recipeName = 'textareaScrollAreaVariants';
  static const List<String> slotNames = ['wrapper', 'textarea'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftTextareaScrollAreaRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftTextareaScrollAreaRecipeStyle(wrapper: s[0], textarea: s[1]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2970, 2298, 1625, 2686, 1001, 1012, 969, 2737, 2915, 1487, 1493, 1924, 1911, 1921, 1920],
    [997, 2970, 2098, 2517, 2575, 2711, 1571, 2841, 1570, 2460, 2647, 2692, 1000, 993, 2843, 2529, 1467, 1475, 1477, 1473],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1],
  ];
}
