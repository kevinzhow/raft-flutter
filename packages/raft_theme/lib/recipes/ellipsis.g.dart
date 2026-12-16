// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `ellipsis`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftEllipsisRecipe].
class RaftEllipsisRecipeStyle {
  const RaftEllipsisRecipeStyle({
    required this.root, required this.text, required this.content, required this.spacer, required this.after});
  final RaftSlotStyle root, text, content, spacer, after;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'text': text, 'content': content, 'spacer': spacer, 'after': after};
}

/// raft-ui recipe `ellipsis` (`dist/components/ellipsis/ellipsis.mjs`, index.mjs:30358).
///
/// Used by: Ellipsis.
abstract final class RaftEllipsisRecipe {
  static const String recipeName = 'ellipsis';
  static const List<String> slotNames = ['root', 'text', 'content', 'spacer', 'after'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('multiline', ['true', 'false'], null, true),
    RaftRecipeAxis('expanded', ['true', 'false'], null, true),
    RaftRecipeAxis('clickable', ['true', 'false'], null, true)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftEllipsisRecipeStyle resolve({
    bool? multiline, bool? expanded, bool? clickable, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([multiline?.toString(), expanded?.toString(), clickable?.toString()], states, tokens);
    return RaftEllipsisRecipeStyle(root: s[0], text: s[1], content: s[2], spacer: s[3], after: s[4]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1739, 2310, 2170, 2023, 2044, 1598, 804],
    [2310, 2920, 2594, 2595],
    [],
    [1529, 1811, 2933, 1344, 1697],
    [1344, 1697, 2741],
    [2310, 1058, 2920, 2594, 2595],
    [2310, 2979, 2973],
    [2310, 1058, 2979, 2973],
    [1739, 2310, 2170, 1518],
    [2310, 1519, 2980, 2073, 2593],
    [1344, 1697, 1529, 1038, 2597],
    [2310, 1519, 2980, 1058, 2073, 2593],
    [2310, 1519, 2980, 2077],
    [2310, 1519, 2980, 1058, 2077],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4], [0, 5, 2, 3, 4], [0, 1, 2, 3, 4], [0, 6, 2, 3, 4], [0, 7, 2, 3, 4], [0, 6, 2, 3, 4],
    [0, 1, 2, 3, 4], [0, 5, 2, 3, 4], [0, 1, 2, 3, 4], [8, 9, 2, 3, 10], [8, 11, 2, 3, 10], [8, 9, 2, 3, 10],
    [8, 12, 2, 3, 10], [8, 13, 2, 3, 10], [8, 12, 2, 3, 10], [8, 9, 2, 3, 10], [8, 11, 2, 3, 10],
    [8, 9, 2, 3, 10], [0, 1, 2, 3, 4], [0, 5, 2, 3, 4], [0, 1, 2, 3, 4], [0, 6, 2, 3, 4], [0, 7, 2, 3, 4],
    [0, 6, 2, 3, 4], [0, 1, 2, 3, 4], [0, 5, 2, 3, 4], [0, 1, 2, 3, 4],
  ];
}
