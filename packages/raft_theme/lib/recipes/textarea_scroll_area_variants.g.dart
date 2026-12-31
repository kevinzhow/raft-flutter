// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `textareaScrollAreaVariants`.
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
    [2977, 2302, 1629, 2693, 1005, 1016, 973, 2744, 2922, 1491, 1497, 1928, 1915, 1925, 1924],
    [1001, 2977, 2102, 2521, 2582, 2718, 1575, 2848, 1574, 2464, 2654, 2699, 1004, 997, 2850, 2533, 1471, 1479, 1481, 1477],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1],
  ];
}
