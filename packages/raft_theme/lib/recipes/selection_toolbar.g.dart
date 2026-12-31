// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `selectionToolbar`.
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

/// raft-ui recipe `selectionToolbar` (`dist/components/selection-toolbar/selection-toolbar.recipe.mjs`, index.mjs:29915).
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
    [2573, 733, 2041, 1029, 2997, 1522, 2054, 2642, 2499, 171],
    [2976, 1586, 2232, 1779, 2630, 2648, 164, 2207, 2702, 977, 2684, 2688, 2743, 2726, 11, 2202, 90, 93],
    [2748, 2583, 2519, 2265, 2981, 2840, 1572, 2850, 2809],
    [1577],
    [2748, 2585, 2981, 2841, 2852, 1321],
    [1586, 2232],
    [..._classPrefix0, 2258, 2256, 2228, 2227, 1323, 1469, 1467, 832, 830, 2250, 2249, 2248, 2247],
    [2791, 2251, 2238],
    [184, 1929, 2765, 2226, 2237],
    [1929, 1329, 484, 2211, 2750, 2633, 788, 2692, 2270, 2275],
    [484, 2750, 788, 2692, 2270],
    [..._classPrefix0, 2256, 2228, 2227, 1323, 1469, 1467, 832, 830, 2250, 2249, 2248, 2247, 2257],
  ];
  static const List<int> _classPrefix0 = [484, 2211, 2750, 2054, 2633, 788, 2692, 2270, 2278];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10], [0, 1, 2, 3, 4, 5, 11, 7, 8, 9, 10],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10],
  ];
}
