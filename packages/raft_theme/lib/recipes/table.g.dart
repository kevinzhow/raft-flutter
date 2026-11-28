// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `table`.
// ignore_for_file: type=lint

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

/// raft-ui recipe `table` (`dist/components/table/table.recipe.mjs`, index.mjs:16407).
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

  static RaftTableRecipeStyle resolve({
    RaftTableRecipeAlign? align,
    bool? sorted,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [align?.css, sorted?.toString()],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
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
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [for (final a in axes) props[a.name]],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return {for (var i = 0; i < slotNames.length; i++) slotNames[i]: s[i]};
  }

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [2775, 944, 978, 1481, 2637, 2648],
    [],
    [363, 364, 366, 365],
    [2212, 2213, 795, 796, 794, 1067, 1071, 1061],
    [2663, 2779, 943, 954, 2454, 2468, 2647, 1474, 2211, 2704, 2650],
    [762, 2783, 943, 954, 2454, 2468],
    [2431, 2638, 2650],
    [2310],
    [
      2484,
      1425,
      1707,
      2775,
      1897,
      1489,
      941,
      934,
      680,
      997,
      2521,
      1830,
      2297,
      1464,
      2374,
      2377,
      2375,
      2376,
      2373,
      2650,
    ],
    [
      2484,
      1425,
      2775,
      1897,
      1489,
      941,
      934,
      2454,
      2468,
      680,
      997,
      2521,
      1830,
      2297,
      1464,
      2374,
      2377,
      2375,
      2376,
      2373,
      2650,
    ],
    [2565, 2549],
    [
      2484,
      1425,
      1707,
      2775,
      1897,
      1489,
      941,
      934,
      680,
      997,
      2521,
      1830,
      2297,
      1464,
      2374,
      2377,
      2375,
      2376,
      2373,
      2648,
    ],
    [
      2484,
      1425,
      2775,
      1897,
      1489,
      941,
      934,
      2454,
      2468,
      680,
      997,
      2521,
      1830,
      2297,
      1464,
      2374,
      2377,
      2375,
      2376,
      2373,
      2648,
    ],
    [2779, 943, 954, 2454, 2468, 2647, 1474, 2211, 2704, 2650, 2668],
    [762, 2783, 943, 954, 2454, 2468, 2668],
    [
      2484,
      1425,
      1707,
      2775,
      1897,
      1489,
      941,
      934,
      680,
      997,
      2521,
      1830,
      2297,
      1464,
      2374,
      2377,
      2375,
      2376,
      2373,
      1903,
      2650,
    ],
    [
      2484,
      1425,
      2775,
      1897,
      1489,
      941,
      934,
      2454,
      2468,
      680,
      997,
      2521,
      1830,
      2297,
      1464,
      2374,
      2377,
      2375,
      2376,
      2373,
      1903,
      2650,
    ],
    [
      2484,
      1425,
      1707,
      2775,
      1897,
      1489,
      941,
      934,
      680,
      997,
      2521,
      1830,
      2297,
      1464,
      2374,
      2377,
      2375,
      2376,
      2373,
      1903,
      2648,
    ],
    [
      2484,
      1425,
      2775,
      1897,
      1489,
      941,
      934,
      2454,
      2468,
      680,
      997,
      2521,
      1830,
      2297,
      1464,
      2374,
      2377,
      2375,
      2376,
      2373,
      1903,
      2648,
    ],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 1, 1, 6, 7, 8, 9, 10],
    [0, 1, 2, 3, 4, 5, 1, 1, 6, 7, 11, 12, 10],
    [0, 1, 2, 3, 4, 5, 1, 1, 6, 7, 8, 9, 10],
    [0, 1, 2, 3, 4, 5, 1, 1, 6, 7, 8, 9, 10],
    [0, 1, 2, 3, 4, 5, 1, 1, 6, 7, 11, 12, 10],
    [0, 1, 2, 3, 4, 5, 1, 1, 6, 7, 8, 9, 10],
    [0, 1, 2, 3, 13, 14, 1, 1, 6, 7, 15, 16, 10],
    [0, 1, 2, 3, 13, 14, 1, 1, 6, 7, 17, 18, 10],
    [0, 1, 2, 3, 13, 14, 1, 1, 6, 7, 15, 16, 10],
  ];
}
