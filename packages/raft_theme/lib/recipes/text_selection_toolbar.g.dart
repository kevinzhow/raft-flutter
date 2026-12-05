// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `textSelectionToolbar`.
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

/// raft-ui recipe `textSelectionToolbar` (`dist/components/text-selection-toolbar/text-selection-toolbar.recipe.mjs`, index.mjs:3869).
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
    [1442, 2188, 1926, 2563, 1506, 2328, 2539, 2336, 2673, 1491, 927, 2522, 2526, 2524, 2576],
    [1442, 2579, 1926, 1507, 2322, 1711, 2538, 2107, 2142, 2478, 2801, 2679, 1841, 702, 1481, 477, 473, 491],
    [2799, 2579, 1708, 930],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2],
  ];
}
