// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `table`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `align` axis of `table`; `css` is the value as written in the raft-ui source.
enum RaftTableRecipeAlign {
  left('left'), right('right');
  const RaftTableRecipeAlign(this.css); final String css;
}

/// Resolved slots of [RaftTableRecipe].
class RaftTableRecipeStyle {
  const RaftTableRecipeStyle({
    required this.root, required this.header, required this.body, required this.row, required this.head,
    required this.cell, required this.colgroup, required this.column, required this.caption,
    required this.sortableHead, required this.sortButton, required this.headSortButton,
    required this.sortArrow});
  final RaftSlotStyle
    root, header, body, row, head, cell, colgroup, column, caption, sortableHead, sortButton, headSortButton,
    sortArrow;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'header': header, 'body': body, 'row': row, 'head': head, 'cell': cell,
    'colgroup': colgroup, 'column': column, 'caption': caption, 'sortableHead': sortableHead,
    'sortButton': sortButton, 'headSortButton': headSortButton, 'sortArrow': sortArrow};
}

/// raft-ui recipe `table` (`dist/components/table/table.recipe.mjs`, index.mjs:17611).
///
/// Used by: Table, TableBody, TableCaption, TableCell, TableColgroup, TableColumn, TableHead, TableHeader, TableRow, TableSortButton, TableSortableHead.
abstract final class RaftTableRecipe {
  static const String recipeName = 'table';
  static const List<String> slotNames = [
    'root', 'header', 'body', 'row', 'head', 'cell', 'colgroup', 'column', 'caption', 'sortableHead',
    'sortButton', 'headSortButton', 'sortArrow'
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('align', ['left', 'right'], null, true),
    RaftRecipeAxis('sorted', ['true', 'false'], null, true)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftTableRecipeStyle resolve({
    RaftTableRecipeAlign? align, bool? sorted, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([align?.css, sorted?.toString()], states, tokens);
    return RaftTableRecipeStyle(
      root: s[0], header: s[1], body: s[2], row: s[3], head: s[4], cell: s[5], colgroup: s[6], column: s[7],
      caption: s[8], sortableHead: s[9], sortButton: s[10], headSortButton: s[11], sortArrow: s[12]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2977, 1007, 1041, 1579, 2840, 2850],
    [],
    [397, 398, 400, 399],
    [2370, 2371, 849, 850, 848, 1135, 1139, 1129],
    [2865, 2981, 1006, 1017, 2639, 2653, 2849, 1572, 2369, 2907, 2852],
    [810, 2986, 1006, 1017, 2639, 2653],
    [2615, 2841, 2852],
    [2479],
    [..._classPrefix0, 2852],
    [..._classPrefix1, 2852],
    [2765, 2748],
    [..._classPrefix0, 2850],
    [..._classPrefix1, 2850],
    [2981, 1006, 1017, 2639, 2653, 2849, 1572, 2369, 2907, 2852, 2870],
    [810, 2986, 1006, 1017, 2639, 2653, 2870],
    [..._classPrefix2, 2852],
    [..._classPrefix3, 2852],
    [..._classPrefix2, 2850],
    [..._classPrefix3, 2850],
  ];
  static const List<int> _classPrefix0 = [2672, 1522, 1826, 2977, 2049, 1588, 1004, 997, 722, 1062, 2711, 1953, 2464, 1562, 2550, 2553, 2551, 2552, 2549];
  static const List<int> _classPrefix1 = [2672, 1522, 2977, 2049, 1588, 1004, 997, 2639, 2653, 722, 1062, 2711, 1953, 2464, 1562, 2550, 2553, 2551, 2552, 2549];
  static const List<int> _classPrefix2 = [..._classPrefix0, 2055];
  static const List<int> _classPrefix3 = [..._classPrefix1, 2055];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    ..._combinationBlock0,
    ..._combinationBlock0,
    [0, 1, 2, 3, 13, 14, 1, 1, 6, 7, 15, 16, 10],
    [0, 1, 2, 3, 13, 14, 1, 1, 6, 7, 17, 18, 10],
    [0, 1, 2, 3, 13, 14, 1, 1, 6, 7, 15, 16, 10],
  ];

  static const List<List<int>> _combinationBlock0 = [
    [0, 1, 2, 3, 4, 5, 1, 1, 6, 7, 8, 9, 10],
    [0, 1, 2, 3, 4, 5, 1, 1, 6, 7, 11, 12, 10],
    [0, 1, 2, 3, 4, 5, 1, 1, 6, 7, 8, 9, 10],
  ];
}
