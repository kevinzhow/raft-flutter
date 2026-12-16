// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `selectionToolbar`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftSelectionToolbarRecipe].
class RaftSelectionToolbarRecipeStyle {
  const RaftSelectionToolbarRecipeStyle({
    required this.dock, required this.root, required this.count, required this.countValue, required this.hint,
    required this.actions, required this.action, required this.actionLabel, required this.actionChevron,
    required this.more, required this.close});
  final RaftSlotStyle
    dock, root, count, countValue, hint, actions, action, actionLabel, actionChevron, more, close;
  Map<String, RaftSlotStyle> get slots => {
    'dock': dock, 'root': root, 'count': count, 'countValue': countValue, 'hint': hint, 'actions': actions,
    'action': action, 'actionLabel': actionLabel, 'actionChevron': actionChevron, 'more': more, 'close': close};
}

/// raft-ui recipe `selectionToolbar` (`dist/components/selection-toolbar/selection-toolbar.recipe.mjs`, index.mjs:29910).
///
/// Used by: SelectionToolbar, SelectionToolbarAction, SelectionToolbarActions, SelectionToolbarClose, SelectionToolbarCount, SelectionToolbarCountValue, SelectionToolbarDock, SelectionToolbarHint, SelectionToolbarMore.
abstract final class RaftSelectionToolbarRecipe {
  static const String recipeName = 'selectionToolbar';
  static const List<String> slotNames = [
    'dock', 'root', 'count', 'countValue', 'hint', 'actions', 'action', 'actionLabel', 'actionChevron',
    'more', 'close'
  ];
  static const List<RaftRecipeAxis> axes = [RaftRecipeAxis('menu', ['true', 'false'], null, true)];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftSelectionToolbarRecipeStyle resolve({
    bool? menu, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([menu?.toString()], states, tokens);
    return RaftSelectionToolbarRecipeStyle(
      dock: s[0], root: s[1], count: s[2], countValue: s[3], hint: s[4], actions: s[5], action: s[6],
      actionLabel: s[7], actionChevron: s[8], more: s[9], close: s[10]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2569, 729, 2037, 1025, 2990, 1518, 2050, 2635, 2495, 170],
    [2969, 1582, 2228, 1775, 2623, 2641, 163, 2203, 2695, 973, 2677, 2681, 2736, 2719, 11, 2198, 90, 93],
    [2741, 2576, 2515, 2261, 2974, 2833, 1568, 2843, 2802],
    [1573],
    [2741, 2578, 2974, 2834, 2845, 1317],
    [1582, 2228],
    [..._classPrefix0, 2254, 2252, 2224, 2223, 1319, 1465, 1463, 828, 826, 2246, 2245, 2244, 2243],
    [2784, 2247, 2234],
    [183, 1925, 2758, 2222, 2233],
    [1925, 1325, 482, 2207, 2743, 2626, 784, 2685, 2266, 2271],
    [482, 2743, 784, 2685, 2266],
    [..._classPrefix0, 2252, 2224, 2223, 1319, 1465, 1463, 828, 826, 2246, 2245, 2244, 2243, 2253],
  ];
  static const List<int> _classPrefix0 = [482, 2207, 2743, 2050, 2626, 784, 2685, 2266, 2274];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10], [0, 1, 2, 3, 4, 5, 11, 7, 8, 9, 10],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10],
  ];
}
