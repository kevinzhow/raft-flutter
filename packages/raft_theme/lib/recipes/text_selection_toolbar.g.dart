// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `textSelectionToolbar`.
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
    [1522, 2314, 2049, 2726, 1588, 2470, 2702, 2480, 2844, 1572, 977, 2684, 2688, 2686, 2743],
    [1522, 2748, 2049, 1589, 2464, 1806, 2701, 2235, 2270, 2638, 2981, 2850, 1940, 739, 1562, 505, 501, 519],
    [2979, 2748, 1803, 980],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2],
  ];
}
