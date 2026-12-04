// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `table`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `align` axis of `table`.
enum RaftTableRecipeAlign {
  left('left'),
  right('right');

  const RaftTableRecipeAlign(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftTableRecipe].
class RaftTableRecipeStyle {
  const RaftTableRecipeStyle({
    required this.root,
    required this.header,
    required this.body,
    required this.row,
    required this.head,
    required this.cell,
    required this.colgroup,
    required this.column,
    required this.caption,
    required this.sortableHead,
    required this.sortButton,
    required this.headSortButton,
    required this.sortArrow,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `header`.
  final RaftSlotStyle header;

  /// Slot `body`.
  final RaftSlotStyle body;

  /// Slot `row`.
  final RaftSlotStyle row;

  /// Slot `head`.
  final RaftSlotStyle head;

  /// Slot `cell`.
  final RaftSlotStyle cell;

  /// Slot `colgroup`.
  final RaftSlotStyle colgroup;

  /// Slot `column`.
  final RaftSlotStyle column;

  /// Slot `caption`.
  final RaftSlotStyle caption;

  /// Slot `sortableHead`.
  final RaftSlotStyle sortableHead;

  /// Slot `sortButton`.
  final RaftSlotStyle sortButton;

  /// Slot `headSortButton`.
  final RaftSlotStyle headSortButton;

  /// Slot `sortArrow`.
  final RaftSlotStyle sortArrow;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'header': header,
    'body': body,
    'row': row,
    'head': head,
    'cell': cell,
    'colgroup': colgroup,
    'column': column,
    'caption': caption,
    'sortableHead': sortableHead,
    'sortButton': sortButton,
    'headSortButton': headSortButton,
    'sortArrow': sortArrow,
  };
}

/// raft-ui recipe `table` (`dist/components/table/table.recipe.mjs`, index.mjs:17209).
///
/// Used by: Table, TableBody, TableCaption, TableCell, TableColgroup, TableColumn, TableHead, TableHeader, TableRow, TableSortButton, TableSortableHead.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftTableRecipe {
  static const String recipeName = 'table';
  static const List<String> slotNames = [
    'root',
    'header',
    'body',
    'row',
    'head',
    'cell',
    'colgroup',
    'column',
    'caption',
    'sortableHead',
    'sortButton',
    'headSortButton',
    'sortArrow',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('align', ['left', 'right'], null, true),
    RaftRecipeAxis('sorted', ['true', 'false'], null, true),
  ];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftTableRecipeStyle resolve({
    RaftTableRecipeAlign? align,
    bool? sorted,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots(
      [align?.css, sorted?.toString()],
      states,
      tokens,
    );
    return RaftTableRecipeStyle(
      root: s[0],
      header: s[1],
      body: s[2],
      row: s[3],
      head: s[4],
      cell: s[5],
      colgroup: s[6],
      column: s[7],
      caption: s[8],
      sortableHead: s[9],
      sortButton: s[10],
      headSortButton: s[11],
      sortArrow: s[12],
    );
  }

  /// Resolve by raw tailwind-variants props (`{'size': 'md'}`); for tooling and tests.
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [2797, 955, 989, 1498, 2669, 2679],
    [],
    [368, 369, 371, 370],
    [2238, 2239, 806, 807, 805, 1079, 1083, 1073],
    [2694, 2801, 954, 965, 2479, 2493, 2678, 1491, 2237, 2736, 2681],
    [769, 2805, 954, 965, 2479, 2493],
    [2456, 2670, 2681],
    [2335],
    [..._classPrefix0, 2681],
    [..._classPrefix1, 2681],
    [2596, 2579],
    [..._classPrefix0, 2679],
    [..._classPrefix1, 2679],
    [2801, 954, 965, 2479, 2493, 2678, 1491, 2237, 2736, 2681, 2699],
    [769, 2805, 954, 965, 2479, 2493, 2699],
    [..._classPrefix2, 2681],
    [..._classPrefix3, 2681],
    [..._classPrefix2, 2679],
    [..._classPrefix3, 2679],
  ];
  static const List<int> _classPrefix0 = [
    2511,
    1442,
    1730,
    2797,
    1926,
    1506,
    952,
    945,
    686,
    1008,
    2548,
    1854,
    2322,
    1481,
    2399,
    2402,
    2400,
    2401,
    2398,
  ];
  static const List<int> _classPrefix1 = [
    2511,
    1442,
    2797,
    1926,
    1506,
    952,
    945,
    2479,
    2493,
    686,
    1008,
    2548,
    1854,
    2322,
    1481,
    2399,
    2402,
    2400,
    2401,
    2398,
  ];
  static const List<int> _classPrefix2 = [..._classPrefix0, 1932];
  static const List<int> _classPrefix3 = [..._classPrefix1, 1932];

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
