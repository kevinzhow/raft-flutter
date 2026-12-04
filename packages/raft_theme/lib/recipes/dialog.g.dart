// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `dialog`.
// ignore_for_file: type=lint

import 'recipe_combination_table.dart';
import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `size` axis of `dialog` (default `md`).
enum RaftDialogRecipeSize {
  sm('sm'),
  md('md'),
  lg('lg'),
  wide('wide');

  const RaftDialogRecipeSize(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// `placement` axis of `dialog`.
enum RaftDialogRecipePlacement {
  center('center'),
  top('top');

  const RaftDialogRecipePlacement(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// `layer` axis of `dialog`.
enum RaftDialogRecipeLayer {
  v0('0'),
  v1('1');

  const RaftDialogRecipeLayer(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftDialogRecipe].
class RaftDialogRecipeStyle {
  const RaftDialogRecipeStyle({
    required this.overlay,
    required this.portal,
    required this.content,
    required this.header,
    required this.body,
    required this.bodyFrame,
    required this.bodyScroll,
    required this.footer,
    required this.footerNote,
    required this.footerActions,
    required this.title,
    required this.description,
  });

  /// Slot `overlay`.
  final RaftSlotStyle overlay;

  /// Slot `portal`.
  final RaftSlotStyle portal;

  /// Slot `content`.
  final RaftSlotStyle content;

  /// Slot `header`.
  final RaftSlotStyle header;

  /// Slot `body`.
  final RaftSlotStyle body;

  /// Slot `bodyFrame`.
  final RaftSlotStyle bodyFrame;

  /// Slot `bodyScroll`.
  final RaftSlotStyle bodyScroll;

  /// Slot `footer`.
  final RaftSlotStyle footer;

  /// Slot `footerNote`.
  final RaftSlotStyle footerNote;

  /// Slot `footerActions`.
  final RaftSlotStyle footerActions;

  /// Slot `title`.
  final RaftSlotStyle title;

  /// Slot `description`.
  final RaftSlotStyle description;

  Map<String, RaftSlotStyle> get slots => {
    'overlay': overlay,
    'portal': portal,
    'content': content,
    'header': header,
    'body': body,
    'bodyFrame': bodyFrame,
    'bodyScroll': bodyScroll,
    'footer': footer,
    'footerNote': footerNote,
    'footerActions': footerActions,
    'title': title,
    'description': description,
  };
}

/// raft-ui recipe `dialog` (`dist/components/dialog/dialog.mjs`, index.mjs:2466).
///
/// Used by: DialogBody, DialogContent, DialogDescription, DialogFooter, DialogFooterNote, DialogHeader, DialogOverlay, DialogTitle.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftDialogRecipe {
  static const String recipeName = 'dialog';
  static const List<String> slotNames = [
    'overlay',
    'portal',
    'content',
    'header',
    'body',
    'bodyFrame',
    'bodyScroll',
    'footer',
    'footerNote',
    'footerActions',
    'title',
    'description',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('size', ['sm', 'md', 'lg', 'wide'], 'md', false),
    RaftRecipeAxis('placement', ['center', 'top'], null, true),
    RaftRecipeAxis('keyboard', ['false', 'true'], null, true),
    RaftRecipeAxis('bar', ['false', 'true'], 'false', false),
    RaftRecipeAxis('layer', ['0', '1'], null, true),
    RaftRecipeAxis('lifted', ['false', 'true'], null, true),
    RaftRecipeAxis('nested', ['false', 'true'], null, true),
    RaftRecipeAxis('start', ['false', 'true'], null, true),
  ];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftDialogRecipeStyle resolve({
    RaftDialogRecipeSize? size,
    RaftDialogRecipePlacement? placement,
    bool? keyboard,
    bool? bar,
    RaftDialogRecipeLayer? layer,
    bool? lifted,
    bool? nested,
    bool? start,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots(
      [
        size?.css,
        placement?.css,
        keyboard?.toString(),
        bar?.toString(),
        layer?.css,
        lifted?.toString(),
        nested?.toString(),
        start?.toString(),
      ],
      states,
      tokens,
    );
    return RaftDialogRecipeStyle(
      overlay: s[0],
      portal: s[1],
      content: s[2],
      header: s[3],
      body: s[4],
      bodyFrame: s[5],
      bodyScroll: s[6],
      footer: s[7],
      footerNote: s[8],
      footerActions: s[9],
      title: s[10],
      description: s[11],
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
    [1441, 1910, 2813, 920],
    [],
    _classPrefix1,
    [1532, 2579, 1540, 1926, 2188, 1508, 2471, 2452, 268, 270],
    [2188, 1443, 2331, 2471, 2455, 2347, 1435, 1498, 2704, 2679],
    [2166, 2188, 1443, 510, 1431],
    [2166, 2188, 1443, 2471, 2450, 2347, 1498, 2704, 2679],
    [
      1442,
      2579,
      1926,
      1932,
      1358,
      1360,
      1356,
      1357,
      1508,
      2471,
      2347,
      1435,
      644,
      142,
    ],
    [1962, 2072, 2065, 2702, 1498, 2678, 2698, 2684, 2160],
    [2214, 1442, 2579, 1926, 1932, 1508, 1358, 1360, 1356, 1357, 1361, 1362],
    [1962, 2188, 2679, 1498, 2690, 1491],
    [1962, 1498, 2704, 2684],
    [
      1442,
      2579,
      1926,
      1358,
      1360,
      1356,
      1357,
      1508,
      2471,
      2347,
      1435,
      644,
      142,
      1450,
      1930,
    ],
    [1441, 1910, 2813, 921],
    [2511, 1924, 2814],
    [1441, 1910, 920, 2814],
    [1441, 1910, 2814, 921],
    [
      1540,
      2188,
      268,
      270,
      1442,
      1686,
      2579,
      1926,
      1508,
      954,
      2471,
      2488,
      966,
      2453,
      102,
    ],
    [2188, 1498, 2704, 1442, 2166, 1443, 2327, 2335, 1436, 2679],
    [
      1442,
      1926,
      1932,
      1358,
      1360,
      1356,
      1357,
      1508,
      142,
      2579,
      972,
      2471,
      966,
      2495,
      1438,
      645,
    ],
    [
      1442,
      1926,
      1358,
      1360,
      1356,
      1357,
      1508,
      142,
      2579,
      972,
      2471,
      966,
      2495,
      1438,
      645,
      1450,
      1930,
    ],
    [..._classPrefix1, 1352, 1355, 1351],
    _classPrefix2,
    [..._classPrefix2, 1352, 1355, 1351],
    _classPrefix3,
    [..._classPrefix3, 1352, 1355, 1351],
    _classPrefix4,
    [..._classPrefix4, 1352, 1355, 1351],
    _classPrefix5,
    [..._classPrefix5, 1352, 1355, 1351],
    _classPrefix6,
    [..._classPrefix6, 1352, 1355, 1351],
    _classPrefix7,
    [..._classPrefix7, 1352, 1355, 1351],
    _classPrefix8,
    [..._classPrefix8, 1352, 1355, 1351],
  ];
  static const List<int> _classPrefix0 = [
    1441,
    2724,
    1953,
    2813,
    1442,
    2788,
    190,
    1446,
    1976,
    2322,
    2326,
    2541,
    927,
    2679,
    2576,
    2522,
    2526,
  ];
  static const List<int> _classPrefix1 = [..._classPrefix0, 2018];
  static const List<int> _classPrefix2 = [..._classPrefix1, 2158, 2159, 2070];
  static const List<int> _classPrefix3 = [..._classPrefix0, 2048];
  static const List<int> _classPrefix4 = [..._classPrefix3, 2158, 2159, 2070];
  static const List<int> _classPrefix5 = [..._classPrefix0, 2019];
  static const List<int> _classPrefix6 = [..._classPrefix5, 2158, 2159, 2070];
  static const List<int> _classPrefix7 = [..._classPrefix0, 2023, 1723];
  static const List<int> _classPrefix8 = [..._classPrefix7, 2158, 2159, 2070];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const _combos = RaftRecipeCombinationTable(5832, [
    RaftRecipeCombinationColumn(
      [(stride: 27, options: 3), (stride: 3, options: 3)],
      [0, 0, 13, 0, 0, 13, 15, 15, 16],
    ),
    RaftRecipeCombinationColumn([(stride: 9, options: 3)], [1, 1, 14]),
    RaftRecipeCombinationColumn(
      [
        (stride: 1458, options: 4),
        (stride: 486, options: 3),
        (stride: 162, options: 3),
      ],
      [
        2,
        2,
        21,
        2,
        2,
        21,
        22,
        22,
        23,
        24,
        24,
        25,
        24,
        24,
        25,
        26,
        26,
        27,
        28,
        28,
        29,
        28,
        28,
        29,
        30,
        30,
        31,
        32,
        32,
        33,
        32,
        32,
        33,
        34,
        34,
        35,
      ],
    ),
    RaftRecipeCombinationColumn([(stride: 81, options: 2)], [3, 17]),
    RaftRecipeCombinationColumn([(stride: 81, options: 2)], [4, 18]),
    RaftRecipeCombinationColumn([], [5]),
    RaftRecipeCombinationColumn([], [6]),
    RaftRecipeCombinationColumn(
      [(stride: 81, options: 2), (stride: 1, options: 3)],
      [7, 7, 12, 19, 19, 20],
    ),
    RaftRecipeCombinationColumn([], [8]),
    RaftRecipeCombinationColumn([], [9]),
    RaftRecipeCombinationColumn([], [10]),
    RaftRecipeCombinationColumn([], [11]),
  ]);
}
