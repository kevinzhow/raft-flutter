// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `toastAction`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftToastActionRecipe].
class RaftToastActionRecipeStyle {
  const RaftToastActionRecipeStyle({
    required this.root, required this.content, required this.loadingIndicator});
  final RaftSlotStyle root, content, loadingIndicator;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'content': content, 'loadingIndicator': loadingIndicator};
}

/// raft-ui recipe `toastAction` (`dist/components/toast/toast.mjs`, index.mjs:20815).
///
/// Used by: ToastAction.
abstract final class RaftToastActionRecipe {
  static const String recipeName = 'toastAction';
  static const List<String> slotNames = ['root', 'content', 'loadingIndicator'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftToastActionRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftToastActionRecipeStyle(root: s[0], content: s[1], loadingIndicator: s[2]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2672, 2452, 2027, 2748, 2049, 2054, 2981, 2726, 1004, 997, 2479, 1579, 2840, 1572, 2857, 1456, 2930, 2405, 770, 756, 763, 799, 776, 734, 2460, 2465, 2467, 1547, 1549, 1478, 1475, 824, 836, 1109, 1111, 499, 501, 70, 485],
    [2672, 3000, 2027, 2049, 2054, 1598, 1110],
    [2573, 733, 2029, 3000, 1522, 2049, 2054],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2],
  ];
}
