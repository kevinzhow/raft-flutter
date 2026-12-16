// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `pane`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftPaneRecipe].
class RaftPaneRecipeStyle {
  const RaftPaneRecipeStyle({
    required this.root, required this.toolRow, required this.toolbar, required this.menu, required this.body});
  final RaftSlotStyle root, toolRow, toolbar, menu, body;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'toolRow': toolRow, 'toolbar': toolbar, 'menu': menu, 'body': body};
}

/// raft-ui recipe `pane` (`dist/components/pane/pane.recipe.mjs`, index.mjs:34841).
///
/// Used by: PaneBody, PaneRoot, PaneToolRow.
abstract final class RaftPaneRecipe {
  static const String recipeName = 'pane';
  static const List<String> slotNames = ['root', 'toolRow', 'toolbar', 'menu', 'body'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftPaneRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftPaneRecipeStyle(root: s[0], toolRow: s[1], toolbar: s[2], menu: s[3], body: s[4]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2665, 1518, 2288, 2310, 1519, 1523, 968],
    [1518, 1790, 2310, 2741, 2045, 1584, 2630, 1002, 1013, 968],
    [2310, 1519, 1584],
    [2146, 2319],
    [2665, 2288, 1519, 2465],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4],
  ];
}
