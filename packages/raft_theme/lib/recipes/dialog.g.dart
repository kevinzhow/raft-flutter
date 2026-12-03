// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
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

/// raft-ui recipe `dialog` (`dist/components/dialog/dialog.mjs`, index.mjs:2377).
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
    [1424, 1881, 2791, 909],
    [],
    _classPrefix1,
    [1514, 2549, 1522, 1897, 2163, 1491, 2446, 2427, 260, 262],
    [2163, 1426, 2306, 2446, 2430, 2321, 1418, 1481, 2672, 2653],
    [2145, 2163, 1426, 507, 1415],
    [2145, 2163, 1426, 2446, 2425, 2321, 1481, 2672, 2653],
    [
      1425,
      2549,
      1897,
      1903,
      1342,
      1344,
      1340,
      1341,
      2234,
      1491,
      2446,
      2321,
      1418,
      638,
      137,
    ],
    [1939, 2046, 2039, 2670, 1481, 2647, 2667, 2653, 2139],
    [
      2188,
      1425,
      2549,
      1897,
      1903,
      1491,
      1342,
      1344,
      1340,
      1341,
      2234,
      1345,
      1346,
    ],
    [1939, 2163, 2648, 1481, 2659, 1474],
    [1939, 1481, 2672, 2653],
    [
      1425,
      2549,
      1897,
      1342,
      1344,
      1340,
      1341,
      2234,
      1491,
      2446,
      2321,
      1418,
      638,
      137,
      1433,
      1901,
    ],
    [1424, 1881, 2791, 910],
    [2484, 1895, 2792],
    [1424, 1881, 909, 2792],
    [1424, 1881, 2792, 910],
    [
      1522,
      2163,
      260,
      262,
      1425,
      1664,
      2549,
      1897,
      1491,
      943,
      2446,
      2463,
      955,
      2428,
      102,
    ],
    [2163, 1481, 2672, 1425, 2145, 1426, 2302, 2310, 1419, 2648],
    [
      1425,
      1897,
      1903,
      1342,
      1344,
      1340,
      1341,
      2234,
      1491,
      137,
      2549,
      961,
      2446,
      955,
      2470,
      1421,
      639,
    ],
    [
      1425,
      1897,
      1342,
      1344,
      1340,
      1341,
      2234,
      1491,
      137,
      2549,
      961,
      2446,
      955,
      2470,
      1421,
      639,
      1433,
      1901,
    ],
    [..._classPrefix1, 1336, 1339, 1334],
    _classPrefix2,
    [..._classPrefix2, 1336, 1339, 1334],
    _classPrefix3,
    [..._classPrefix3, 1336, 1339, 1334],
    _classPrefix4,
    [..._classPrefix4, 1336, 1339, 1334],
    _classPrefix5,
    [..._classPrefix5, 1336, 1339, 1334],
    _classPrefix6,
    [..._classPrefix6, 1336, 1339, 1334],
    _classPrefix7,
    [..._classPrefix7, 1336, 1339, 1334],
    _classPrefix8,
    [..._classPrefix8, 1336, 1339, 1334],
  ];
  static const List<int> _classPrefix0 = [
    1424,
    2692,
    1930,
    2791,
    1425,
    2767,
    183,
    1429,
    1952,
    2297,
    2301,
    2514,
    916,
    2648,
    2546,
    2495,
    2499,
  ];
  static const List<int> _classPrefix1 = [..._classPrefix0, 1994];
  static const List<int> _classPrefix2 = [..._classPrefix1, 2137, 2138, 2044];
  static const List<int> _classPrefix3 = [..._classPrefix0, 2022];
  static const List<int> _classPrefix4 = [..._classPrefix3, 2137, 2138, 2044];
  static const List<int> _classPrefix5 = [..._classPrefix0, 1995];
  static const List<int> _classPrefix6 = [..._classPrefix5, 2137, 2138, 2044];
  static const List<int> _classPrefix7 = [..._classPrefix0, 1999, 1701];
  static const List<int> _classPrefix8 = [..._classPrefix7, 2137, 2138, 2044];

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
