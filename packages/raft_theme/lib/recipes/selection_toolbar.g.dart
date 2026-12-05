// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `selectionToolbar`.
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

/// raft-ui recipe `selectionToolbar` (`dist/components/selection-toolbar/selection-toolbar.recipe.mjs`, index.mjs:29103).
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
    [2418, 697, 1919, 977, 2816, 1442, 1931, 2482, 2355, 158],
    [2796, 1504, 2103, 1686, 2470, 2488, 152, 2078, 2539, 927, 2522, 2526, 2576, 9, 2074, 84, 87],
    [2579, 2427, 2372, 2137, 2801, 2669, 1491, 2679, 2639],
    [1496],
    [2579, 2429, 2801, 2670, 2681, 1254],
    [1504, 2103],
    [..._classPrefix0, 2130, 2128, 2099, 2098, 1256, 1391, 1389, 790, 788, 2122, 2121, 2120, 2119],
    [2622, 2123, 2110],
    [170, 1832, 2596, 2097, 2109],
    [1832, 1262, 456, 2083, 2581, 2473, 747, 2530, 2142, 2149],
    [456, 2581, 747, 2530, 2142],
    [..._classPrefix0, 2128, 2099, 2098, 1256, 1391, 1389, 790, 788, 2122, 2121, 2120, 2119, 2129],
  ];
  static const List<int> _classPrefix0 = [456, 2083, 2581, 1931, 2473, 747, 2530, 2142, 2152];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10], [0, 1, 2, 3, 4, 5, 11, 7, 8, 9, 10],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10],
  ];
}
