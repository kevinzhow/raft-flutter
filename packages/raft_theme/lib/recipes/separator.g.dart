// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `separator`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `orientation` axis of `separator`; `css` is the value as written in the raft-ui source.
enum RaftSeparatorRecipeOrientation {
  horizontal('horizontal'), vertical('vertical');
  const RaftSeparatorRecipeOrientation(this.css); final String css;
}

/// Resolved slots of [RaftSeparatorRecipe].
class RaftSeparatorRecipeStyle {
  const RaftSeparatorRecipeStyle({
    required this.root, required this.labeledRoot, required this.labeledLine, required this.labeledContent});
  final RaftSlotStyle root, labeledRoot, labeledLine, labeledContent;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'labeledRoot': labeledRoot, 'labeledLine': labeledLine, 'labeledContent': labeledContent};
}

/// raft-ui recipe `separator` (`dist/components/separator/separator.mjs`, index.mjs:21738).
///
/// Used by: Separator.
abstract final class RaftSeparatorRecipe {
  static const String recipeName = 'separator';
  static const List<String> slotNames = ['root', 'labeledRoot', 'labeledLine', 'labeledContent'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('orientation', ['horizontal', 'vertical'], null, true)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftSeparatorRecipeStyle resolve({
    RaftSeparatorRecipeOrientation? orientation, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([orientation?.css], states, tokens);
    return RaftSeparatorRecipeStyle(root: s[0], labeledRoot: s[1], labeledLine: s[2], labeledContent: s[3]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2741, 976],
    [1611, 1619, 2045, 1588, 2648],
    [2970, 2741, 1824, 976],
    [2310, 1575, 2842, 1576, 2845],
    [2741, 976, 1824, 2970],
    [2741, 976, 2972, 2728],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3], [4, 1, 2, 3], [5, 1, 2, 3],
  ];
}
