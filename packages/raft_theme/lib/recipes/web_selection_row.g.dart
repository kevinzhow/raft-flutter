// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `webSelectionRow`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftWebSelectionRowRecipe].
class RaftWebSelectionRowRecipeStyle {
  const RaftWebSelectionRowRecipeStyle({
    required this.root, required this.leading, required this.label, required this.indicator});
  final RaftSlotStyle root, leading, label, indicator;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'leading': leading, 'label': label, 'indicator': indicator};
}

/// raft-ui recipe `webSelectionRow` (`Web src/components/ui/SelectionPopover.tsx sha256:68e48fd24e79864ab93b72dc425eb5a036b68d286e48ca909a54d18b33d5ade1`, index.mjs:1).
///
/// Used by: SelectionPopoverOptionRow.
abstract final class RaftWebSelectionRowRecipe {
  static const String recipeName = 'webSelectionRow';
  static const List<String> slotNames = ['root', 'leading', 'label', 'indicator'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('checked', ['true', 'false'], 'false', false),
    RaftRecipeAxis('disabled', ['true', 'false'], 'false', false),
    RaftRecipeAxis('italic', ['true', 'false'], 'false', false)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftWebSelectionRowRecipeStyle resolve({
    bool? checked, bool? disabled, bool? italic, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([checked?.toString(), disabled?.toString(), italic?.toString()], states, tokens);
    return RaftWebSelectionRowRecipeStyle(root: s[0], leading: s[1], label: s[2], indicator: s[3]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [..._classPrefix0, 1057, 2844],
    [1518, 2762, 2741, 2045, 2050],
    [2974, 2848],
    [2741, 2843, 2768],
    [2920],
    [..._classPrefix1, 1568],
    [..._classPrefix1, 1572],
  ];
  static const List<int> _classPrefix0 = [1518, 1777, 2970, 2045, 2049, 1586, 2465, 2694, 2631, 2858, 2833, 2460];
  static const List<int> _classPrefix1 = [..._classPrefix0, 2843, 1934, 1534];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3], [0, 1, 4, 3], [5, 1, 2, 3], [5, 1, 4, 3], [0, 1, 2, 3], [0, 1, 4, 3], [6, 1, 2, 3],
    [6, 1, 4, 3],
  ];
}
