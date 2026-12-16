// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `toastAction`.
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

/// raft-ui recipe `toastAction` (`dist/components/toast/toast.mjs`, index.mjs:20810).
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
    [2665, 2448, 2023, 2741, 2045, 2050, 2974, 2719, 1000, 993, 2475, 1575, 2833, 1568, 2850, 1452, 2923, 2401, 766, 752, 759, 795, 772, 730, 2456, 2461, 2463, 1543, 1545, 1474, 1471, 820, 832, 1105, 1107, 497, 499, 70, 483],
    [2665, 2993, 2023, 2045, 2050, 1594, 1106],
    [2569, 729, 2025, 2993, 1518, 2045, 2050],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2],
  ];
}
