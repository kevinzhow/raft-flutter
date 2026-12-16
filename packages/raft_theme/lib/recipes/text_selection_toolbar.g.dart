// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `textSelectionToolbar`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftTextSelectionToolbarRecipe].
class RaftTextSelectionToolbarRecipeStyle {
  const RaftTextSelectionToolbarRecipeStyle({
    required this.toolbar, required this.button, required this.separator});
  final RaftSlotStyle toolbar, button, separator;
  Map<String, RaftSlotStyle> get slots => {'toolbar': toolbar, 'button': button, 'separator': separator};
}

/// raft-ui recipe `textSelectionToolbar` (`dist/components/text-selection-toolbar/text-selection-toolbar.recipe.mjs`, index.mjs:3963).
///
/// Used by: TextSelectionToolbar, TextSelectionToolbarButton, TextSelectionToolbarSeparator.
abstract final class RaftTextSelectionToolbarRecipe {
  static const String recipeName = 'textSelectionToolbar';
  static const List<String> slotNames = ['toolbar', 'button', 'separator'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftTextSelectionToolbarRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftTextSelectionToolbarRecipeStyle(toolbar: s[0], button: s[1], separator: s[2]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1518, 2310, 2045, 2719, 1584, 2466, 2695, 2476, 2837, 1568, 973, 2677, 2681, 2679, 2736],
    [1518, 2741, 2045, 1585, 2460, 1802, 2694, 2231, 2266, 2631, 2974, 2843, 1936, 735, 1558, 503, 499, 517],
    [2972, 2741, 1799, 976],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2],
  ];
}
