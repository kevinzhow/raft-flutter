// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `dialog`.
// ignore_for_file: type=lint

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
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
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
      recipeName: recipeName,
      slotNames: slotNames,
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
    [1424, 1881, 2791, 909],
    [],
    _classList2,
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
    [..._classList2, 1336, 1339, 1334],
    _classList22,
    [..._classList22, 1336, 1339, 1334],
    _classList24,
    [..._classList24, 1336, 1339, 1334],
    _classList26,
    [..._classList26, 1336, 1339, 1334],
    _classList28,
    [..._classList28, 1336, 1339, 1334],
    _classList30,
    [..._classList30, 1336, 1339, 1334],
    _classList32,
    [..._classList32, 1336, 1339, 1334],
    _classList34,
    [..._classList34, 1336, 1339, 1334],
  ];
  static const List<int> _classList2 = [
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
    1994,
  ];
  static const List<int> _classList22 = [..._classList2, 2137, 2138, 2044];
  static const List<int> _classList24 = [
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
    2022,
  ];
  static const List<int> _classList26 = [..._classList24, 2137, 2138, 2044];
  static const List<int> _classList28 = [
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
    1995,
  ];
  static const List<int> _classList30 = [..._classList28, 2137, 2138, 2044];
  static const List<int> _classList32 = [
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
    1999,
    1701,
  ];
  static const List<int> _classList34 = [..._classList32, 2137, 2138, 2044];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    ..._combinationBlock29,
    ..._combinationBlock29,
    ..._combinationBlock44,
    ..._combinationBlock44,
    ..._combinationBlock48,
    ..._combinationBlock48,
    ..._combinationBlock50,
    ..._combinationBlock50,
    ..._combinationBlock51,
    ..._combinationBlock51,
    [16, 14, 23, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 14, 23, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 14, 23, 3, 4, 5, 6, 12, 8, 9, 10, 11],
    ..._combinationBlock55,
    ..._combinationBlock55,
    ..._combinationBlock57,
    ..._combinationBlock57,
    ..._combinationBlock58,
    ..._combinationBlock58,
    [16, 14, 23, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 14, 23, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 14, 23, 17, 18, 5, 6, 20, 8, 9, 10, 11],
    ..._combinationBlock88,
    ..._combinationBlock88,
    ..._combinationBlock103,
    ..._combinationBlock103,
    ..._combinationBlock107,
    ..._combinationBlock107,
    ..._combinationBlock109,
    ..._combinationBlock109,
    ..._combinationBlock110,
    ..._combinationBlock110,
    [16, 14, 27, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 14, 27, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 14, 27, 3, 4, 5, 6, 12, 8, 9, 10, 11],
    ..._combinationBlock114,
    ..._combinationBlock114,
    ..._combinationBlock116,
    ..._combinationBlock116,
    ..._combinationBlock117,
    ..._combinationBlock117,
    [16, 14, 27, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 14, 27, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 14, 27, 17, 18, 5, 6, 20, 8, 9, 10, 11],
    ..._combinationBlock147,
    ..._combinationBlock147,
    ..._combinationBlock162,
    ..._combinationBlock162,
    ..._combinationBlock166,
    ..._combinationBlock166,
    ..._combinationBlock168,
    ..._combinationBlock168,
    ..._combinationBlock169,
    ..._combinationBlock169,
    [16, 14, 31, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 14, 31, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 14, 31, 3, 4, 5, 6, 12, 8, 9, 10, 11],
    ..._combinationBlock173,
    ..._combinationBlock173,
    ..._combinationBlock175,
    ..._combinationBlock175,
    ..._combinationBlock176,
    ..._combinationBlock176,
    [16, 14, 31, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 14, 31, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 14, 31, 17, 18, 5, 6, 20, 8, 9, 10, 11],
    ..._combinationBlock206,
    ..._combinationBlock206,
    ..._combinationBlock221,
    ..._combinationBlock221,
    ..._combinationBlock225,
    ..._combinationBlock225,
    ..._combinationBlock227,
    ..._combinationBlock227,
    ..._combinationBlock228,
    ..._combinationBlock228,
    [16, 14, 35, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 14, 35, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 14, 35, 3, 4, 5, 6, 12, 8, 9, 10, 11],
    ..._combinationBlock232,
    ..._combinationBlock232,
    ..._combinationBlock234,
    ..._combinationBlock234,
    ..._combinationBlock235,
    ..._combinationBlock235,
    [16, 14, 35, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 14, 35, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 14, 35, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock0 = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 1, 2, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock1 = [
    ..._combinationBlock0,
    ..._combinationBlock0,
    [13, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 2, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock2 = [
    [0, 14, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 14, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 14, 2, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock3 = [
    ..._combinationBlock1,
    ..._combinationBlock1,
    ..._combinationBlock2,
    ..._combinationBlock2,
    [13, 14, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 14, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 14, 2, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock4 = [
    [15, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 2, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock5 = [
    ..._combinationBlock4,
    ..._combinationBlock4,
    [16, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 2, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock6 = [
    [15, 14, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 14, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 14, 2, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock7 = [
    [0, 1, 2, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 1, 2, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 1, 2, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock8 = [
    ..._combinationBlock7,
    ..._combinationBlock7,
    [13, 1, 2, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 1, 2, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 1, 2, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock9 = [
    [0, 14, 2, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 14, 2, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 14, 2, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock10 = [
    ..._combinationBlock8,
    ..._combinationBlock8,
    ..._combinationBlock9,
    ..._combinationBlock9,
    [13, 14, 2, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 14, 2, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 14, 2, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock11 = [
    [15, 1, 2, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 1, 2, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 1, 2, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock12 = [
    ..._combinationBlock11,
    ..._combinationBlock11,
    [16, 1, 2, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 1, 2, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 1, 2, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock13 = [
    [15, 14, 2, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 14, 2, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 14, 2, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock14 = [
    ..._combinationBlock3,
    ..._combinationBlock3,
    ..._combinationBlock5,
    ..._combinationBlock5,
    ..._combinationBlock6,
    ..._combinationBlock6,
    [16, 14, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 14, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 14, 2, 3, 4, 5, 6, 12, 8, 9, 10, 11],
    ..._combinationBlock10,
    ..._combinationBlock10,
    ..._combinationBlock12,
    ..._combinationBlock12,
    ..._combinationBlock13,
    ..._combinationBlock13,
    [16, 14, 2, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 14, 2, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 14, 2, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock15 = [
    [0, 1, 21, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 1, 21, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 1, 21, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock16 = [
    ..._combinationBlock15,
    ..._combinationBlock15,
    [13, 1, 21, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 21, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 21, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock17 = [
    [0, 14, 21, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 14, 21, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 14, 21, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock18 = [
    ..._combinationBlock16,
    ..._combinationBlock16,
    ..._combinationBlock17,
    ..._combinationBlock17,
    [13, 14, 21, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 14, 21, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 14, 21, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock19 = [
    [15, 1, 21, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 21, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 21, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock20 = [
    ..._combinationBlock19,
    ..._combinationBlock19,
    [16, 1, 21, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 21, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 21, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock21 = [
    [15, 14, 21, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 14, 21, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 14, 21, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock22 = [
    [0, 1, 21, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 1, 21, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 1, 21, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock23 = [
    ..._combinationBlock22,
    ..._combinationBlock22,
    [13, 1, 21, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 1, 21, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 1, 21, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock24 = [
    [0, 14, 21, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 14, 21, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 14, 21, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock25 = [
    ..._combinationBlock23,
    ..._combinationBlock23,
    ..._combinationBlock24,
    ..._combinationBlock24,
    [13, 14, 21, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 14, 21, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 14, 21, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock26 = [
    [15, 1, 21, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 1, 21, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 1, 21, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock27 = [
    ..._combinationBlock26,
    ..._combinationBlock26,
    [16, 1, 21, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 1, 21, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 1, 21, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock28 = [
    [15, 14, 21, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 14, 21, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 14, 21, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock29 = [
    ..._combinationBlock14,
    ..._combinationBlock14,
    ..._combinationBlock18,
    ..._combinationBlock18,
    ..._combinationBlock20,
    ..._combinationBlock20,
    ..._combinationBlock21,
    ..._combinationBlock21,
    [16, 14, 21, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 14, 21, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 14, 21, 3, 4, 5, 6, 12, 8, 9, 10, 11],
    ..._combinationBlock25,
    ..._combinationBlock25,
    ..._combinationBlock27,
    ..._combinationBlock27,
    ..._combinationBlock28,
    ..._combinationBlock28,
    [16, 14, 21, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 14, 21, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 14, 21, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock30 = [
    [0, 1, 22, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 1, 22, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 1, 22, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock31 = [
    ..._combinationBlock30,
    ..._combinationBlock30,
    [13, 1, 22, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 22, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 22, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock32 = [
    [0, 14, 22, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 14, 22, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 14, 22, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock33 = [
    ..._combinationBlock31,
    ..._combinationBlock31,
    ..._combinationBlock32,
    ..._combinationBlock32,
    [13, 14, 22, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 14, 22, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 14, 22, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock34 = [
    [15, 1, 22, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 22, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 22, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock35 = [
    ..._combinationBlock34,
    ..._combinationBlock34,
    [16, 1, 22, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 22, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 22, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock36 = [
    [15, 14, 22, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 14, 22, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 14, 22, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock37 = [
    [0, 1, 22, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 1, 22, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 1, 22, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock38 = [
    ..._combinationBlock37,
    ..._combinationBlock37,
    [13, 1, 22, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 1, 22, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 1, 22, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock39 = [
    [0, 14, 22, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 14, 22, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 14, 22, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock40 = [
    ..._combinationBlock38,
    ..._combinationBlock38,
    ..._combinationBlock39,
    ..._combinationBlock39,
    [13, 14, 22, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 14, 22, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 14, 22, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock41 = [
    [15, 1, 22, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 1, 22, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 1, 22, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock42 = [
    ..._combinationBlock41,
    ..._combinationBlock41,
    [16, 1, 22, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 1, 22, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 1, 22, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock43 = [
    [15, 14, 22, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 14, 22, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 14, 22, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock44 = [
    ..._combinationBlock33,
    ..._combinationBlock33,
    ..._combinationBlock35,
    ..._combinationBlock35,
    ..._combinationBlock36,
    ..._combinationBlock36,
    [16, 14, 22, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 14, 22, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 14, 22, 3, 4, 5, 6, 12, 8, 9, 10, 11],
    ..._combinationBlock40,
    ..._combinationBlock40,
    ..._combinationBlock42,
    ..._combinationBlock42,
    ..._combinationBlock43,
    ..._combinationBlock43,
    [16, 14, 22, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 14, 22, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 14, 22, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock45 = [
    [0, 1, 23, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 1, 23, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 1, 23, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock46 = [
    ..._combinationBlock45,
    ..._combinationBlock45,
    [13, 1, 23, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 23, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 23, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock47 = [
    [0, 14, 23, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 14, 23, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 14, 23, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock48 = [
    ..._combinationBlock46,
    ..._combinationBlock46,
    ..._combinationBlock47,
    ..._combinationBlock47,
    [13, 14, 23, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 14, 23, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 14, 23, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock49 = [
    [15, 1, 23, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 23, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 23, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock50 = [
    ..._combinationBlock49,
    ..._combinationBlock49,
    [16, 1, 23, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 23, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 23, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock51 = [
    [15, 14, 23, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 14, 23, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 14, 23, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock52 = [
    [0, 1, 23, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 1, 23, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 1, 23, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock53 = [
    ..._combinationBlock52,
    ..._combinationBlock52,
    [13, 1, 23, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 1, 23, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 1, 23, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock54 = [
    [0, 14, 23, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 14, 23, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 14, 23, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock55 = [
    ..._combinationBlock53,
    ..._combinationBlock53,
    ..._combinationBlock54,
    ..._combinationBlock54,
    [13, 14, 23, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 14, 23, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 14, 23, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock56 = [
    [15, 1, 23, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 1, 23, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 1, 23, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock57 = [
    ..._combinationBlock56,
    ..._combinationBlock56,
    [16, 1, 23, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 1, 23, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 1, 23, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock58 = [
    [15, 14, 23, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 14, 23, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 14, 23, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock59 = [
    [0, 1, 24, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 1, 24, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 1, 24, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock60 = [
    ..._combinationBlock59,
    ..._combinationBlock59,
    [13, 1, 24, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 24, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 24, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock61 = [
    [0, 14, 24, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 14, 24, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 14, 24, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock62 = [
    ..._combinationBlock60,
    ..._combinationBlock60,
    ..._combinationBlock61,
    ..._combinationBlock61,
    [13, 14, 24, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 14, 24, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 14, 24, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock63 = [
    [15, 1, 24, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 24, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 24, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock64 = [
    ..._combinationBlock63,
    ..._combinationBlock63,
    [16, 1, 24, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 24, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 24, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock65 = [
    [15, 14, 24, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 14, 24, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 14, 24, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock66 = [
    [0, 1, 24, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 1, 24, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 1, 24, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock67 = [
    ..._combinationBlock66,
    ..._combinationBlock66,
    [13, 1, 24, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 1, 24, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 1, 24, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock68 = [
    [0, 14, 24, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 14, 24, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 14, 24, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock69 = [
    ..._combinationBlock67,
    ..._combinationBlock67,
    ..._combinationBlock68,
    ..._combinationBlock68,
    [13, 14, 24, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 14, 24, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 14, 24, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock70 = [
    [15, 1, 24, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 1, 24, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 1, 24, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock71 = [
    ..._combinationBlock70,
    ..._combinationBlock70,
    [16, 1, 24, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 1, 24, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 1, 24, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock72 = [
    [15, 14, 24, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 14, 24, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 14, 24, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock73 = [
    ..._combinationBlock62,
    ..._combinationBlock62,
    ..._combinationBlock64,
    ..._combinationBlock64,
    ..._combinationBlock65,
    ..._combinationBlock65,
    [16, 14, 24, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 14, 24, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 14, 24, 3, 4, 5, 6, 12, 8, 9, 10, 11],
    ..._combinationBlock69,
    ..._combinationBlock69,
    ..._combinationBlock71,
    ..._combinationBlock71,
    ..._combinationBlock72,
    ..._combinationBlock72,
    [16, 14, 24, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 14, 24, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 14, 24, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock74 = [
    [0, 1, 25, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 1, 25, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 1, 25, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock75 = [
    ..._combinationBlock74,
    ..._combinationBlock74,
    [13, 1, 25, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 25, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 25, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock76 = [
    [0, 14, 25, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 14, 25, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 14, 25, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock77 = [
    ..._combinationBlock75,
    ..._combinationBlock75,
    ..._combinationBlock76,
    ..._combinationBlock76,
    [13, 14, 25, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 14, 25, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 14, 25, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock78 = [
    [15, 1, 25, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 25, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 25, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock79 = [
    ..._combinationBlock78,
    ..._combinationBlock78,
    [16, 1, 25, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 25, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 25, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock80 = [
    [15, 14, 25, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 14, 25, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 14, 25, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock81 = [
    [0, 1, 25, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 1, 25, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 1, 25, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock82 = [
    ..._combinationBlock81,
    ..._combinationBlock81,
    [13, 1, 25, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 1, 25, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 1, 25, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock83 = [
    [0, 14, 25, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 14, 25, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 14, 25, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock84 = [
    ..._combinationBlock82,
    ..._combinationBlock82,
    ..._combinationBlock83,
    ..._combinationBlock83,
    [13, 14, 25, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 14, 25, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 14, 25, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock85 = [
    [15, 1, 25, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 1, 25, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 1, 25, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock86 = [
    ..._combinationBlock85,
    ..._combinationBlock85,
    [16, 1, 25, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 1, 25, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 1, 25, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock87 = [
    [15, 14, 25, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 14, 25, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 14, 25, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock88 = [
    ..._combinationBlock73,
    ..._combinationBlock73,
    ..._combinationBlock77,
    ..._combinationBlock77,
    ..._combinationBlock79,
    ..._combinationBlock79,
    ..._combinationBlock80,
    ..._combinationBlock80,
    [16, 14, 25, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 14, 25, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 14, 25, 3, 4, 5, 6, 12, 8, 9, 10, 11],
    ..._combinationBlock84,
    ..._combinationBlock84,
    ..._combinationBlock86,
    ..._combinationBlock86,
    ..._combinationBlock87,
    ..._combinationBlock87,
    [16, 14, 25, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 14, 25, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 14, 25, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock89 = [
    [0, 1, 26, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 1, 26, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 1, 26, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock90 = [
    ..._combinationBlock89,
    ..._combinationBlock89,
    [13, 1, 26, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 26, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 26, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock91 = [
    [0, 14, 26, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 14, 26, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 14, 26, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock92 = [
    ..._combinationBlock90,
    ..._combinationBlock90,
    ..._combinationBlock91,
    ..._combinationBlock91,
    [13, 14, 26, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 14, 26, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 14, 26, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock93 = [
    [15, 1, 26, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 26, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 26, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock94 = [
    ..._combinationBlock93,
    ..._combinationBlock93,
    [16, 1, 26, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 26, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 26, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock95 = [
    [15, 14, 26, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 14, 26, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 14, 26, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock96 = [
    [0, 1, 26, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 1, 26, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 1, 26, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock97 = [
    ..._combinationBlock96,
    ..._combinationBlock96,
    [13, 1, 26, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 1, 26, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 1, 26, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock98 = [
    [0, 14, 26, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 14, 26, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 14, 26, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock99 = [
    ..._combinationBlock97,
    ..._combinationBlock97,
    ..._combinationBlock98,
    ..._combinationBlock98,
    [13, 14, 26, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 14, 26, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 14, 26, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock100 = [
    [15, 1, 26, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 1, 26, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 1, 26, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock101 = [
    ..._combinationBlock100,
    ..._combinationBlock100,
    [16, 1, 26, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 1, 26, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 1, 26, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock102 = [
    [15, 14, 26, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 14, 26, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 14, 26, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock103 = [
    ..._combinationBlock92,
    ..._combinationBlock92,
    ..._combinationBlock94,
    ..._combinationBlock94,
    ..._combinationBlock95,
    ..._combinationBlock95,
    [16, 14, 26, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 14, 26, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 14, 26, 3, 4, 5, 6, 12, 8, 9, 10, 11],
    ..._combinationBlock99,
    ..._combinationBlock99,
    ..._combinationBlock101,
    ..._combinationBlock101,
    ..._combinationBlock102,
    ..._combinationBlock102,
    [16, 14, 26, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 14, 26, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 14, 26, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock104 = [
    [0, 1, 27, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 1, 27, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 1, 27, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock105 = [
    ..._combinationBlock104,
    ..._combinationBlock104,
    [13, 1, 27, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 27, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 27, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock106 = [
    [0, 14, 27, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 14, 27, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 14, 27, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock107 = [
    ..._combinationBlock105,
    ..._combinationBlock105,
    ..._combinationBlock106,
    ..._combinationBlock106,
    [13, 14, 27, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 14, 27, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 14, 27, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock108 = [
    [15, 1, 27, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 27, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 27, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock109 = [
    ..._combinationBlock108,
    ..._combinationBlock108,
    [16, 1, 27, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 27, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 27, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock110 = [
    [15, 14, 27, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 14, 27, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 14, 27, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock111 = [
    [0, 1, 27, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 1, 27, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 1, 27, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock112 = [
    ..._combinationBlock111,
    ..._combinationBlock111,
    [13, 1, 27, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 1, 27, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 1, 27, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock113 = [
    [0, 14, 27, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 14, 27, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 14, 27, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock114 = [
    ..._combinationBlock112,
    ..._combinationBlock112,
    ..._combinationBlock113,
    ..._combinationBlock113,
    [13, 14, 27, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 14, 27, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 14, 27, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock115 = [
    [15, 1, 27, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 1, 27, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 1, 27, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock116 = [
    ..._combinationBlock115,
    ..._combinationBlock115,
    [16, 1, 27, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 1, 27, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 1, 27, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock117 = [
    [15, 14, 27, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 14, 27, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 14, 27, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock118 = [
    [0, 1, 28, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 1, 28, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 1, 28, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock119 = [
    ..._combinationBlock118,
    ..._combinationBlock118,
    [13, 1, 28, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 28, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 28, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock120 = [
    [0, 14, 28, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 14, 28, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 14, 28, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock121 = [
    ..._combinationBlock119,
    ..._combinationBlock119,
    ..._combinationBlock120,
    ..._combinationBlock120,
    [13, 14, 28, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 14, 28, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 14, 28, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock122 = [
    [15, 1, 28, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 28, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 28, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock123 = [
    ..._combinationBlock122,
    ..._combinationBlock122,
    [16, 1, 28, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 28, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 28, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock124 = [
    [15, 14, 28, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 14, 28, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 14, 28, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock125 = [
    [0, 1, 28, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 1, 28, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 1, 28, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock126 = [
    ..._combinationBlock125,
    ..._combinationBlock125,
    [13, 1, 28, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 1, 28, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 1, 28, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock127 = [
    [0, 14, 28, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 14, 28, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 14, 28, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock128 = [
    ..._combinationBlock126,
    ..._combinationBlock126,
    ..._combinationBlock127,
    ..._combinationBlock127,
    [13, 14, 28, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 14, 28, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 14, 28, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock129 = [
    [15, 1, 28, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 1, 28, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 1, 28, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock130 = [
    ..._combinationBlock129,
    ..._combinationBlock129,
    [16, 1, 28, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 1, 28, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 1, 28, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock131 = [
    [15, 14, 28, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 14, 28, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 14, 28, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock132 = [
    ..._combinationBlock121,
    ..._combinationBlock121,
    ..._combinationBlock123,
    ..._combinationBlock123,
    ..._combinationBlock124,
    ..._combinationBlock124,
    [16, 14, 28, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 14, 28, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 14, 28, 3, 4, 5, 6, 12, 8, 9, 10, 11],
    ..._combinationBlock128,
    ..._combinationBlock128,
    ..._combinationBlock130,
    ..._combinationBlock130,
    ..._combinationBlock131,
    ..._combinationBlock131,
    [16, 14, 28, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 14, 28, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 14, 28, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock133 = [
    [0, 1, 29, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 1, 29, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 1, 29, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock134 = [
    ..._combinationBlock133,
    ..._combinationBlock133,
    [13, 1, 29, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 29, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 29, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock135 = [
    [0, 14, 29, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 14, 29, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 14, 29, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock136 = [
    ..._combinationBlock134,
    ..._combinationBlock134,
    ..._combinationBlock135,
    ..._combinationBlock135,
    [13, 14, 29, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 14, 29, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 14, 29, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock137 = [
    [15, 1, 29, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 29, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 29, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock138 = [
    ..._combinationBlock137,
    ..._combinationBlock137,
    [16, 1, 29, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 29, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 29, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock139 = [
    [15, 14, 29, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 14, 29, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 14, 29, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock140 = [
    [0, 1, 29, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 1, 29, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 1, 29, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock141 = [
    ..._combinationBlock140,
    ..._combinationBlock140,
    [13, 1, 29, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 1, 29, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 1, 29, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock142 = [
    [0, 14, 29, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 14, 29, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 14, 29, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock143 = [
    ..._combinationBlock141,
    ..._combinationBlock141,
    ..._combinationBlock142,
    ..._combinationBlock142,
    [13, 14, 29, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 14, 29, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 14, 29, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock144 = [
    [15, 1, 29, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 1, 29, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 1, 29, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock145 = [
    ..._combinationBlock144,
    ..._combinationBlock144,
    [16, 1, 29, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 1, 29, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 1, 29, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock146 = [
    [15, 14, 29, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 14, 29, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 14, 29, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock147 = [
    ..._combinationBlock132,
    ..._combinationBlock132,
    ..._combinationBlock136,
    ..._combinationBlock136,
    ..._combinationBlock138,
    ..._combinationBlock138,
    ..._combinationBlock139,
    ..._combinationBlock139,
    [16, 14, 29, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 14, 29, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 14, 29, 3, 4, 5, 6, 12, 8, 9, 10, 11],
    ..._combinationBlock143,
    ..._combinationBlock143,
    ..._combinationBlock145,
    ..._combinationBlock145,
    ..._combinationBlock146,
    ..._combinationBlock146,
    [16, 14, 29, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 14, 29, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 14, 29, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock148 = [
    [0, 1, 30, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 1, 30, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 1, 30, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock149 = [
    ..._combinationBlock148,
    ..._combinationBlock148,
    [13, 1, 30, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 30, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 30, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock150 = [
    [0, 14, 30, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 14, 30, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 14, 30, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock151 = [
    ..._combinationBlock149,
    ..._combinationBlock149,
    ..._combinationBlock150,
    ..._combinationBlock150,
    [13, 14, 30, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 14, 30, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 14, 30, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock152 = [
    [15, 1, 30, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 30, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 30, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock153 = [
    ..._combinationBlock152,
    ..._combinationBlock152,
    [16, 1, 30, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 30, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 30, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock154 = [
    [15, 14, 30, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 14, 30, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 14, 30, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock155 = [
    [0, 1, 30, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 1, 30, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 1, 30, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock156 = [
    ..._combinationBlock155,
    ..._combinationBlock155,
    [13, 1, 30, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 1, 30, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 1, 30, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock157 = [
    [0, 14, 30, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 14, 30, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 14, 30, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock158 = [
    ..._combinationBlock156,
    ..._combinationBlock156,
    ..._combinationBlock157,
    ..._combinationBlock157,
    [13, 14, 30, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 14, 30, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 14, 30, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock159 = [
    [15, 1, 30, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 1, 30, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 1, 30, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock160 = [
    ..._combinationBlock159,
    ..._combinationBlock159,
    [16, 1, 30, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 1, 30, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 1, 30, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock161 = [
    [15, 14, 30, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 14, 30, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 14, 30, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock162 = [
    ..._combinationBlock151,
    ..._combinationBlock151,
    ..._combinationBlock153,
    ..._combinationBlock153,
    ..._combinationBlock154,
    ..._combinationBlock154,
    [16, 14, 30, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 14, 30, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 14, 30, 3, 4, 5, 6, 12, 8, 9, 10, 11],
    ..._combinationBlock158,
    ..._combinationBlock158,
    ..._combinationBlock160,
    ..._combinationBlock160,
    ..._combinationBlock161,
    ..._combinationBlock161,
    [16, 14, 30, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 14, 30, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 14, 30, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock163 = [
    [0, 1, 31, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 1, 31, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 1, 31, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock164 = [
    ..._combinationBlock163,
    ..._combinationBlock163,
    [13, 1, 31, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 31, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 31, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock165 = [
    [0, 14, 31, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 14, 31, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 14, 31, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock166 = [
    ..._combinationBlock164,
    ..._combinationBlock164,
    ..._combinationBlock165,
    ..._combinationBlock165,
    [13, 14, 31, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 14, 31, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 14, 31, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock167 = [
    [15, 1, 31, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 31, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 31, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock168 = [
    ..._combinationBlock167,
    ..._combinationBlock167,
    [16, 1, 31, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 31, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 31, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock169 = [
    [15, 14, 31, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 14, 31, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 14, 31, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock170 = [
    [0, 1, 31, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 1, 31, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 1, 31, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock171 = [
    ..._combinationBlock170,
    ..._combinationBlock170,
    [13, 1, 31, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 1, 31, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 1, 31, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock172 = [
    [0, 14, 31, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 14, 31, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 14, 31, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock173 = [
    ..._combinationBlock171,
    ..._combinationBlock171,
    ..._combinationBlock172,
    ..._combinationBlock172,
    [13, 14, 31, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 14, 31, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 14, 31, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock174 = [
    [15, 1, 31, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 1, 31, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 1, 31, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock175 = [
    ..._combinationBlock174,
    ..._combinationBlock174,
    [16, 1, 31, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 1, 31, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 1, 31, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock176 = [
    [15, 14, 31, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 14, 31, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 14, 31, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock177 = [
    [0, 1, 32, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 1, 32, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 1, 32, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock178 = [
    ..._combinationBlock177,
    ..._combinationBlock177,
    [13, 1, 32, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 32, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 32, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock179 = [
    [0, 14, 32, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 14, 32, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 14, 32, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock180 = [
    ..._combinationBlock178,
    ..._combinationBlock178,
    ..._combinationBlock179,
    ..._combinationBlock179,
    [13, 14, 32, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 14, 32, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 14, 32, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock181 = [
    [15, 1, 32, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 32, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 32, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock182 = [
    ..._combinationBlock181,
    ..._combinationBlock181,
    [16, 1, 32, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 32, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 32, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock183 = [
    [15, 14, 32, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 14, 32, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 14, 32, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock184 = [
    [0, 1, 32, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 1, 32, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 1, 32, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock185 = [
    ..._combinationBlock184,
    ..._combinationBlock184,
    [13, 1, 32, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 1, 32, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 1, 32, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock186 = [
    [0, 14, 32, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 14, 32, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 14, 32, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock187 = [
    ..._combinationBlock185,
    ..._combinationBlock185,
    ..._combinationBlock186,
    ..._combinationBlock186,
    [13, 14, 32, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 14, 32, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 14, 32, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock188 = [
    [15, 1, 32, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 1, 32, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 1, 32, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock189 = [
    ..._combinationBlock188,
    ..._combinationBlock188,
    [16, 1, 32, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 1, 32, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 1, 32, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock190 = [
    [15, 14, 32, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 14, 32, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 14, 32, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock191 = [
    ..._combinationBlock180,
    ..._combinationBlock180,
    ..._combinationBlock182,
    ..._combinationBlock182,
    ..._combinationBlock183,
    ..._combinationBlock183,
    [16, 14, 32, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 14, 32, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 14, 32, 3, 4, 5, 6, 12, 8, 9, 10, 11],
    ..._combinationBlock187,
    ..._combinationBlock187,
    ..._combinationBlock189,
    ..._combinationBlock189,
    ..._combinationBlock190,
    ..._combinationBlock190,
    [16, 14, 32, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 14, 32, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 14, 32, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock192 = [
    [0, 1, 33, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 1, 33, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 1, 33, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock193 = [
    ..._combinationBlock192,
    ..._combinationBlock192,
    [13, 1, 33, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 33, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 33, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock194 = [
    [0, 14, 33, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 14, 33, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 14, 33, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock195 = [
    ..._combinationBlock193,
    ..._combinationBlock193,
    ..._combinationBlock194,
    ..._combinationBlock194,
    [13, 14, 33, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 14, 33, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 14, 33, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock196 = [
    [15, 1, 33, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 33, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 33, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock197 = [
    ..._combinationBlock196,
    ..._combinationBlock196,
    [16, 1, 33, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 33, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 33, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock198 = [
    [15, 14, 33, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 14, 33, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 14, 33, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock199 = [
    [0, 1, 33, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 1, 33, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 1, 33, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock200 = [
    ..._combinationBlock199,
    ..._combinationBlock199,
    [13, 1, 33, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 1, 33, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 1, 33, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock201 = [
    [0, 14, 33, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 14, 33, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 14, 33, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock202 = [
    ..._combinationBlock200,
    ..._combinationBlock200,
    ..._combinationBlock201,
    ..._combinationBlock201,
    [13, 14, 33, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 14, 33, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 14, 33, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock203 = [
    [15, 1, 33, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 1, 33, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 1, 33, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock204 = [
    ..._combinationBlock203,
    ..._combinationBlock203,
    [16, 1, 33, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 1, 33, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 1, 33, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock205 = [
    [15, 14, 33, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 14, 33, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 14, 33, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock206 = [
    ..._combinationBlock191,
    ..._combinationBlock191,
    ..._combinationBlock195,
    ..._combinationBlock195,
    ..._combinationBlock197,
    ..._combinationBlock197,
    ..._combinationBlock198,
    ..._combinationBlock198,
    [16, 14, 33, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 14, 33, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 14, 33, 3, 4, 5, 6, 12, 8, 9, 10, 11],
    ..._combinationBlock202,
    ..._combinationBlock202,
    ..._combinationBlock204,
    ..._combinationBlock204,
    ..._combinationBlock205,
    ..._combinationBlock205,
    [16, 14, 33, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 14, 33, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 14, 33, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock207 = [
    [0, 1, 34, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 1, 34, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 1, 34, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock208 = [
    ..._combinationBlock207,
    ..._combinationBlock207,
    [13, 1, 34, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 34, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 34, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock209 = [
    [0, 14, 34, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 14, 34, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 14, 34, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock210 = [
    ..._combinationBlock208,
    ..._combinationBlock208,
    ..._combinationBlock209,
    ..._combinationBlock209,
    [13, 14, 34, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 14, 34, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 14, 34, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock211 = [
    [15, 1, 34, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 34, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 34, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock212 = [
    ..._combinationBlock211,
    ..._combinationBlock211,
    [16, 1, 34, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 34, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 34, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock213 = [
    [15, 14, 34, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 14, 34, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 14, 34, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock214 = [
    [0, 1, 34, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 1, 34, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 1, 34, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock215 = [
    ..._combinationBlock214,
    ..._combinationBlock214,
    [13, 1, 34, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 1, 34, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 1, 34, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock216 = [
    [0, 14, 34, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 14, 34, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 14, 34, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock217 = [
    ..._combinationBlock215,
    ..._combinationBlock215,
    ..._combinationBlock216,
    ..._combinationBlock216,
    [13, 14, 34, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 14, 34, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 14, 34, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock218 = [
    [15, 1, 34, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 1, 34, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 1, 34, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock219 = [
    ..._combinationBlock218,
    ..._combinationBlock218,
    [16, 1, 34, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 1, 34, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 1, 34, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock220 = [
    [15, 14, 34, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 14, 34, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 14, 34, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock221 = [
    ..._combinationBlock210,
    ..._combinationBlock210,
    ..._combinationBlock212,
    ..._combinationBlock212,
    ..._combinationBlock213,
    ..._combinationBlock213,
    [16, 14, 34, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 14, 34, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 14, 34, 3, 4, 5, 6, 12, 8, 9, 10, 11],
    ..._combinationBlock217,
    ..._combinationBlock217,
    ..._combinationBlock219,
    ..._combinationBlock219,
    ..._combinationBlock220,
    ..._combinationBlock220,
    [16, 14, 34, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 14, 34, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 14, 34, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock222 = [
    [0, 1, 35, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 1, 35, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 1, 35, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock223 = [
    ..._combinationBlock222,
    ..._combinationBlock222,
    [13, 1, 35, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 35, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 35, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock224 = [
    [0, 14, 35, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 14, 35, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 14, 35, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock225 = [
    ..._combinationBlock223,
    ..._combinationBlock223,
    ..._combinationBlock224,
    ..._combinationBlock224,
    [13, 14, 35, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 14, 35, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 14, 35, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock226 = [
    [15, 1, 35, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 35, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 35, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock227 = [
    ..._combinationBlock226,
    ..._combinationBlock226,
    [16, 1, 35, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 35, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 35, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock228 = [
    [15, 14, 35, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 14, 35, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 14, 35, 3, 4, 5, 6, 12, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock229 = [
    [0, 1, 35, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 1, 35, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 1, 35, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock230 = [
    ..._combinationBlock229,
    ..._combinationBlock229,
    [13, 1, 35, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 1, 35, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 1, 35, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock231 = [
    [0, 14, 35, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 14, 35, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [0, 14, 35, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock232 = [
    ..._combinationBlock230,
    ..._combinationBlock230,
    ..._combinationBlock231,
    ..._combinationBlock231,
    [13, 14, 35, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 14, 35, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [13, 14, 35, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock233 = [
    [15, 1, 35, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 1, 35, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 1, 35, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock234 = [
    ..._combinationBlock233,
    ..._combinationBlock233,
    [16, 1, 35, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 1, 35, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [16, 1, 35, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];

  static const List<List<int>> _combinationBlock235 = [
    [15, 14, 35, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 14, 35, 17, 18, 5, 6, 19, 8, 9, 10, 11],
    [15, 14, 35, 17, 18, 5, 6, 20, 8, 9, 10, 11],
  ];
}
