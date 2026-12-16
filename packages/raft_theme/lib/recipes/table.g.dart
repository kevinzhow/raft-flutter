// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `table`.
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

/// raft-ui recipe `table` (`dist/components/table/table.recipe.mjs`, index.mjs:17606).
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
    [2970, 1003, 1037, 1575, 2833, 2843],
    [],
    [395, 396, 398, 397],
    [2366, 2367, 845, 846, 844, 1131, 1135, 1125],
    [2858, 2974, 1002, 1013, 2632, 2646, 2842, 1568, 2365, 2900, 2845],
    [806, 2979, 1002, 1013, 2632, 2646],
    [2608, 2834, 2845],
    [2475],
    [..._classPrefix0, 2845],
    [..._classPrefix1, 2845],
    [2758, 2741],
    [..._classPrefix0, 2843],
    [..._classPrefix1, 2843],
    [2974, 1002, 1013, 2632, 2646, 2842, 1568, 2365, 2900, 2845, 2863],
    [806, 2979, 1002, 1013, 2632, 2646, 2863],
    [..._classPrefix2, 2845],
    [..._classPrefix3, 2845],
    [..._classPrefix2, 2843],
    [..._classPrefix3, 2843],
  ];
  static const List<int> _classPrefix0 = [2665, 1518, 1822, 2970, 2045, 1584, 1000, 993, 718, 1058, 2704, 1949, 2460, 1558, 2546, 2549, 2547, 2548, 2545];
  static const List<int> _classPrefix1 = [2665, 1518, 2970, 2045, 1584, 1000, 993, 2632, 2646, 718, 1058, 2704, 1949, 2460, 1558, 2546, 2549, 2547, 2548, 2545];
  static const List<int> _classPrefix2 = [..._classPrefix0, 2051];
  static const List<int> _classPrefix3 = [..._classPrefix1, 2051];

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
