// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `drawer`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `side` axis of `drawer`.
enum RaftDrawerRecipeSide {
  down('down'),
  up('up'),
  left('left'),
  right('right');

  const RaftDrawerRecipeSide(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// `axis` axis of `drawer`.
enum RaftDrawerRecipeAxis {
  x('x'),
  y('y');

  const RaftDrawerRecipeAxis(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftDrawerRecipe].
class RaftDrawerRecipeStyle {
  const RaftDrawerRecipeStyle({
    required this.overlay,
    required this.popup,
    required this.content,
    required this.swipeHandle,
    required this.viewport,
    required this.close,
    required this.closeButton,
    required this.closeIcon,
    required this.header,
    required this.body,
    required this.bodyFrame,
    required this.bodyScroll,
    required this.footer,
    required this.actions,
    required this.title,
    required this.description,
  });

  /// Slot `overlay`.
  final RaftSlotStyle overlay;

  /// Slot `popup`.
  final RaftSlotStyle popup;

  /// Slot `content`.
  final RaftSlotStyle content;

  /// Slot `swipeHandle`.
  final RaftSlotStyle swipeHandle;

  /// Slot `viewport`.
  final RaftSlotStyle viewport;

  /// Slot `close`.
  final RaftSlotStyle close;

  /// Slot `closeButton`.
  final RaftSlotStyle closeButton;

  /// Slot `closeIcon`.
  final RaftSlotStyle closeIcon;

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

  /// Slot `actions`.
  final RaftSlotStyle actions;

  /// Slot `title`.
  final RaftSlotStyle title;

  /// Slot `description`.
  final RaftSlotStyle description;

  Map<String, RaftSlotStyle> get slots => {
    'overlay': overlay,
    'popup': popup,
    'content': content,
    'swipeHandle': swipeHandle,
    'viewport': viewport,
    'close': close,
    'closeButton': closeButton,
    'closeIcon': closeIcon,
    'header': header,
    'body': body,
    'bodyFrame': bodyFrame,
    'bodyScroll': bodyScroll,
    'footer': footer,
    'actions': actions,
    'title': title,
    'description': description,
  };
}

/// raft-ui recipe `drawer` (`dist/components/drawer/drawer.recipe.mjs`, index.mjs:3056).
///
/// Used by: DrawerActions, DrawerBody, DrawerClose, DrawerContent, DrawerDescription, DrawerFooter, DrawerHeader, DrawerOverlay, DrawerTitle.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftDrawerRecipe {
  static const String recipeName = 'drawer';
  static const List<String> slotNames = [
    'overlay',
    'popup',
    'content',
    'swipeHandle',
    'viewport',
    'close',
    'closeButton',
    'closeIcon',
    'header',
    'body',
    'bodyFrame',
    'bodyScroll',
    'footer',
    'actions',
    'title',
    'description',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('side', ['down', 'up', 'left', 'right'], null, true),
    RaftRecipeAxis('axis', ['x', 'y'], null, true),
    RaftRecipeAxis('snapPoints', ['true', 'false'], null, true),
    RaftRecipeAxis('nested', ['false', 'true'], null, true),
  ];

  static RaftDrawerRecipeStyle resolve({
    RaftDrawerRecipeSide? side,
    RaftDrawerRecipeAxis? axis,
    bool? snapPoints,
    bool? nested,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [side?.css, axis?.css, snapPoints?.toString(), nested?.toString()],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return RaftDrawerRecipeStyle(
      overlay: s[0],
      popup: s[1],
      content: s[2],
      swipeHandle: s[3],
      viewport: s[4],
      close: s[5],
      closeButton: s[6],
      closeIcon: s[7],
      header: s[8],
      body: s[9],
      bodyFrame: s[10],
      bodyScroll: s[11],
      footer: s[12],
      actions: s[13],
      title: s[14],
      description: s[15],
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
    _classPrefix1,
    _classPrefix5,
    [
      2726,
      1390,
      1401,
      2185,
      1595,
      1596,
      1425,
      2145,
      2163,
      1426,
      1429,
      2509,
      2535,
      1606,
    ],
    _classPrefix6,
    [2395, 1424, 1881, 2791, 2533],
    [2549],
    [2551, 2503, 723, 705, 541],
    [2587],
    [1425, 1429, 1900, 1489, 2456, 2434, 2325, 2663],
    _classPrefix7,
    [2145, 1426],
    [1425, 2145, 1426, 1429, 1900, 2446, 2426, 2319, 2663, 603],
    [2198, 2473, 2456, 2433, 2327],
    [1425, 2775, 1429, 1900, 11, 1491],
    [2667, 2648, 2023, 2663, 1481, 2659, 1474],
    [2667, 2023, 2663, 1481, 2637, 2653],
    _classPrefix8,
    [..._classPrefix1, 518],
    [..._classPrefix8, 518],
    [..._classPrefix9, 526, 533, 1432, 1893, 2775, 2009, 516],
    [..._classPrefix6, 2207, 1678, 2745, 863, 810, 868, 835],
    _classPrefix10,
    [1425, 1426, 1429, 603, 1900, 2663, 2145, 2306, 2446, 2426, 2319],
    [2198, 961, 955, 2446, 2470],
    [1425, 2775, 1900, 1491, 1432, 1433, 1903, 10],
    [2667, 2648, 1481, 2659, 1474, 2163, 2023, 1426, 2663],
    [2667, 1481, 2637, 2653, 2023, 2663],
    [..._classPrefix5, 527, 534, 1285, 2202, 2045, 1890],
    [..._classPrefix6, 2202, 2746, 844, 809, 1683, 862, 834, 870],
    [..._classPrefix11, 2306],
    [..._classPrefix12, 527, 534, 1285, 2202, 2045, 1890, 509],
    [..._classPrefix11, 2307, 1588],
    _classPrefix14,
    [..._classPrefix6, 864],
    [1425, 1429, 1900, 1489, 2456, 2325, 2663, 2431],
    [
      ..._classPrefix9,
      515,
      531,
      538,
      2152,
      1951,
      2522,
      2336,
      526,
      533,
      1432,
      1893,
      2775,
      2009,
      516,
    ],
    [..._classPrefix10, 2431],
    [..._classPrefix14, 527, 534, 1285, 2202, 2045, 1890],
    [
      ..._classPrefix15,
      515,
      531,
      538,
      965,
      2152,
      1951,
      2522,
      516,
      2336,
      527,
      534,
      1285,
      2202,
      2045,
      1890,
      509,
    ],
    _classPrefix16,
    _classPrefix18,
    [
      ..._classPrefix9,
      514,
      532,
      537,
      1950,
      2510,
      2440,
      526,
      533,
      1432,
      1893,
      2775,
      2009,
      516,
    ],
    [..._classPrefix18, 2207, 1678, 2745, 863, 810, 868, 835],
    [..._classPrefix16, 527, 534, 1285, 2202, 2045, 1890],
    [..._classPrefix18, 2202, 2746, 844, 809, 1683, 862, 834, 870],
    [
      ..._classPrefix15,
      514,
      532,
      537,
      2689,
      1950,
      2510,
      516,
      2440,
      527,
      534,
      1285,
      2202,
      2045,
      1890,
      509,
    ],
    [..._classPrefix19, 1927],
    _classPrefix20,
    [
      ..._classPrefix9,
      512,
      530,
      535,
      1927,
      526,
      533,
      1432,
      1893,
      2775,
      2009,
      516,
    ],
    [..._classPrefix20, 2207, 1678, 2745, 863, 810, 868, 835],
    [..._classPrefix19, 527, 534, 1285, 2202, 2045, 1890],
    [..._classPrefix20, 2202, 2746, 844, 809, 1683, 862, 834, 870],
    [..._classPrefix12, 512, 530, 535, 527, 534, 1285, 2202, 2045, 1890, 509],
    [..._classPrefix21, 2487],
    _classPrefix22,
    [
      ..._classPrefix9,
      513,
      529,
      536,
      2487,
      526,
      533,
      1432,
      1893,
      2775,
      2009,
      516,
    ],
    [..._classPrefix22, 2207, 1678, 2745, 863, 810, 868, 835],
    [..._classPrefix21, 527, 534, 1285, 2202, 2045, 1890],
    [..._classPrefix12, 513, 529, 536, 527, 534, 1285, 2202, 2045, 1890, 509],
  ];
  static const List<int> _classPrefix0 = [
    2283,
    2726,
    1391,
    1401,
    1349,
    1224,
    1223,
    1218,
    2185,
    1424,
    1881,
    2791,
    2158,
    2533,
    2597,
  ];
  static const List<int> _classPrefix1 = [..._classPrefix0, 909];
  static const List<int> _classPrefix2 = [
    508,
    511,
    503,
    520,
    528,
    521,
    519,
    522,
    523,
    525,
    524,
    2288,
    2705,
    2279,
    939,
    2720,
    1393,
    1398,
    2782,
    1220,
    1351,
    1349,
    1347,
    1226,
    1223,
    1213,
    1356,
    1287,
    2185,
    1631,
    2394,
    1424,
    2791,
    1425,
    1662,
  ];
  static const List<int> _classPrefix3 = [..._classPrefix2, 1429, 2297];
  static const List<int> _classPrefix4 = [..._classPrefix3, 517];
  static const List<int> _classPrefix5 = [
    ..._classPrefix4,
    510,
    1286,
    916,
    2648,
    2546,
    2495,
    2499,
  ];
  static const List<int> _classPrefix6 = [
    2726,
    1390,
    2185,
    1595,
    1596,
    2484,
    2789,
    2549,
    995,
    2533,
    698,
    811,
    829,
    857,
    816,
  ];
  static const List<int> _classPrefix7 = [
    1425,
    1426,
    1429,
    1900,
    2456,
    2431,
    2327,
    2663,
    603,
  ];
  static const List<int> _classPrefix8 = [..._classPrefix0, 910];
  static const List<int> _classPrefix9 = [
    ..._classPrefix2,
    2297,
    510,
    1286,
    916,
    2648,
    2546,
    2495,
    2499,
  ];
  static const List<int> _classPrefix10 = [
    1425,
    2143,
    2549,
    1432,
    1897,
    1901,
    1491,
    2463,
    2663,
    943,
    955,
    2444,
    260,
    262,
  ];
  static const List<int> _classPrefix11 = [..._classPrefix7, 2145];
  static const List<int> _classPrefix12 = [
    ..._classPrefix4,
    1286,
    916,
    2648,
    2546,
    2495,
    2499,
  ];
  static const List<int> _classPrefix13 = [
    ..._classPrefix3,
    510,
    1286,
    916,
    2648,
    2546,
    2495,
    2499,
  ];
  static const List<int> _classPrefix14 = [
    ..._classPrefix13,
    515,
    531,
    538,
    965,
    2152,
    1951,
    2522,
    516,
    2336,
  ];
  static const List<int> _classPrefix15 = [
    ..._classPrefix3,
    1286,
    916,
    2648,
    2546,
    2495,
    2499,
  ];
  static const List<int> _classPrefix16 = [
    ..._classPrefix13,
    514,
    532,
    537,
    2689,
    1950,
    2510,
    516,
    2440,
  ];
  static const List<int> _classPrefix17 = [..._classPrefix6, 2287];
  static const List<int> _classPrefix18 = [..._classPrefix17, 828];
  static const List<int> _classPrefix19 = [..._classPrefix5, 512, 530, 535];
  static const List<int> _classPrefix20 = [..._classPrefix17, 853];
  static const List<int> _classPrefix21 = [..._classPrefix5, 513, 529, 536];
  static const List<int> _classPrefix22 = [..._classPrefix6, 845];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    ..._combinationBlock0,
    [17, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
    [17, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
    [18, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
    ..._combinationBlock0,
    ..._combinationBlock1,
    [17, 19, 2, 20, 4, 5, 6, 7, 21, 22, 10, 11, 23, 24, 25, 26],
    [17, 19, 2, 20, 4, 5, 6, 7, 21, 22, 10, 11, 23, 24, 25, 26],
    [18, 19, 2, 20, 4, 5, 6, 7, 21, 22, 10, 11, 23, 24, 25, 26],
    ..._combinationBlock1,
    ..._combinationBlock2,
    [17, 30, 2, 28, 4, 5, 6, 7, 8, 31, 10, 11, 12, 13, 14, 15],
    [17, 30, 2, 28, 4, 5, 6, 7, 8, 31, 10, 11, 12, 13, 14, 15],
    [18, 30, 2, 28, 4, 5, 6, 7, 8, 31, 10, 11, 12, 13, 14, 15],
    ..._combinationBlock2,
    ..._combinationBlock3,
    [17, 32, 2, 33, 4, 5, 6, 7, 34, 9, 10, 11, 12, 13, 14, 15],
    [17, 32, 2, 33, 4, 5, 6, 7, 34, 9, 10, 11, 12, 13, 14, 15],
    [18, 32, 2, 33, 4, 5, 6, 7, 34, 9, 10, 11, 12, 13, 14, 15],
    ..._combinationBlock3,
    ..._combinationBlock4,
    [17, 35, 2, 20, 4, 5, 6, 7, 36, 22, 10, 11, 23, 24, 25, 26],
    [17, 35, 2, 20, 4, 5, 6, 7, 36, 22, 10, 11, 23, 24, 25, 26],
    [18, 35, 2, 20, 4, 5, 6, 7, 36, 22, 10, 11, 23, 24, 25, 26],
    ..._combinationBlock4,
    ..._combinationBlock5,
    [17, 38, 2, 28, 4, 5, 6, 7, 34, 31, 10, 11, 12, 13, 14, 15],
    [17, 38, 2, 28, 4, 5, 6, 7, 34, 31, 10, 11, 12, 13, 14, 15],
    [18, 38, 2, 28, 4, 5, 6, 7, 34, 31, 10, 11, 12, 13, 14, 15],
    ..._combinationBlock5,
    ..._combinationBlock6,
    [17, 39, 2, 40, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
    [17, 39, 2, 40, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
    [18, 39, 2, 40, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
    ..._combinationBlock6,
    ..._combinationBlock7,
    [17, 41, 2, 42, 4, 5, 6, 7, 21, 22, 10, 11, 23, 24, 25, 26],
    [17, 41, 2, 42, 4, 5, 6, 7, 21, 22, 10, 11, 23, 24, 25, 26],
    [18, 41, 2, 42, 4, 5, 6, 7, 21, 22, 10, 11, 23, 24, 25, 26],
    ..._combinationBlock7,
    ..._combinationBlock8,
    [17, 45, 2, 44, 4, 5, 6, 7, 8, 31, 10, 11, 12, 13, 14, 15],
    [17, 45, 2, 44, 4, 5, 6, 7, 8, 31, 10, 11, 12, 13, 14, 15],
    [18, 45, 2, 44, 4, 5, 6, 7, 8, 31, 10, 11, 12, 13, 14, 15],
    ..._combinationBlock8,
    ..._combinationBlock9,
    [17, 46, 2, 47, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
    [17, 46, 2, 47, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
    [18, 46, 2, 47, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
    ..._combinationBlock9,
    ..._combinationBlock10,
    [17, 48, 2, 49, 4, 5, 6, 7, 21, 22, 10, 11, 23, 24, 25, 26],
    [17, 48, 2, 49, 4, 5, 6, 7, 21, 22, 10, 11, 23, 24, 25, 26],
    [18, 48, 2, 49, 4, 5, 6, 7, 21, 22, 10, 11, 23, 24, 25, 26],
    ..._combinationBlock10,
    ..._combinationBlock11,
    [17, 52, 2, 51, 4, 5, 6, 7, 8, 31, 10, 11, 12, 13, 14, 15],
    [17, 52, 2, 51, 4, 5, 6, 7, 8, 31, 10, 11, 12, 13, 14, 15],
    [18, 52, 2, 51, 4, 5, 6, 7, 8, 31, 10, 11, 12, 13, 14, 15],
    ..._combinationBlock11,
    ..._combinationBlock12,
    [17, 53, 2, 54, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
    [17, 53, 2, 54, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
    [18, 53, 2, 54, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
    ..._combinationBlock12,
    ..._combinationBlock13,
    [17, 55, 2, 56, 4, 5, 6, 7, 21, 22, 10, 11, 23, 24, 25, 26],
    [17, 55, 2, 56, 4, 5, 6, 7, 21, 22, 10, 11, 23, 24, 25, 26],
    [18, 55, 2, 56, 4, 5, 6, 7, 21, 22, 10, 11, 23, 24, 25, 26],
    ..._combinationBlock13,
    ..._combinationBlock14,
    [17, 58, 2, 28, 4, 5, 6, 7, 8, 31, 10, 11, 12, 13, 14, 15],
    [17, 58, 2, 28, 4, 5, 6, 7, 8, 31, 10, 11, 12, 13, 14, 15],
    [18, 58, 2, 28, 4, 5, 6, 7, 8, 31, 10, 11, 12, 13, 14, 15],
    ..._combinationBlock14,
  ];

  static const List<List<int>> _combinationBlock0 = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
    [16, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
  ];

  static const List<List<int>> _combinationBlock1 = [
    [0, 19, 2, 20, 4, 5, 6, 7, 21, 22, 10, 11, 23, 24, 25, 26],
    [0, 19, 2, 20, 4, 5, 6, 7, 21, 22, 10, 11, 23, 24, 25, 26],
    [16, 19, 2, 20, 4, 5, 6, 7, 21, 22, 10, 11, 23, 24, 25, 26],
  ];

  static const List<List<int>> _combinationBlock2 = [
    [0, 27, 2, 28, 4, 5, 6, 7, 8, 29, 10, 11, 12, 13, 14, 15],
    [0, 27, 2, 28, 4, 5, 6, 7, 8, 29, 10, 11, 12, 13, 14, 15],
    [16, 27, 2, 28, 4, 5, 6, 7, 8, 29, 10, 11, 12, 13, 14, 15],
  ];

  static const List<List<int>> _combinationBlock3 = [
    [0, 32, 2, 33, 4, 5, 6, 7, 34, 9, 10, 11, 12, 13, 14, 15],
    [0, 32, 2, 33, 4, 5, 6, 7, 34, 9, 10, 11, 12, 13, 14, 15],
    [16, 32, 2, 33, 4, 5, 6, 7, 34, 9, 10, 11, 12, 13, 14, 15],
  ];

  static const List<List<int>> _combinationBlock4 = [
    [0, 35, 2, 20, 4, 5, 6, 7, 36, 22, 10, 11, 23, 24, 25, 26],
    [0, 35, 2, 20, 4, 5, 6, 7, 36, 22, 10, 11, 23, 24, 25, 26],
    [16, 35, 2, 20, 4, 5, 6, 7, 36, 22, 10, 11, 23, 24, 25, 26],
  ];

  static const List<List<int>> _combinationBlock5 = [
    [0, 37, 2, 28, 4, 5, 6, 7, 34, 29, 10, 11, 12, 13, 14, 15],
    [0, 37, 2, 28, 4, 5, 6, 7, 34, 29, 10, 11, 12, 13, 14, 15],
    [16, 37, 2, 28, 4, 5, 6, 7, 34, 29, 10, 11, 12, 13, 14, 15],
  ];

  static const List<List<int>> _combinationBlock6 = [
    [0, 39, 2, 40, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
    [0, 39, 2, 40, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
    [16, 39, 2, 40, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
  ];

  static const List<List<int>> _combinationBlock7 = [
    [0, 41, 2, 42, 4, 5, 6, 7, 21, 22, 10, 11, 23, 24, 25, 26],
    [0, 41, 2, 42, 4, 5, 6, 7, 21, 22, 10, 11, 23, 24, 25, 26],
    [16, 41, 2, 42, 4, 5, 6, 7, 21, 22, 10, 11, 23, 24, 25, 26],
  ];

  static const List<List<int>> _combinationBlock8 = [
    [0, 43, 2, 44, 4, 5, 6, 7, 8, 29, 10, 11, 12, 13, 14, 15],
    [0, 43, 2, 44, 4, 5, 6, 7, 8, 29, 10, 11, 12, 13, 14, 15],
    [16, 43, 2, 44, 4, 5, 6, 7, 8, 29, 10, 11, 12, 13, 14, 15],
  ];

  static const List<List<int>> _combinationBlock9 = [
    [0, 46, 2, 47, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
    [0, 46, 2, 47, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
    [16, 46, 2, 47, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
  ];

  static const List<List<int>> _combinationBlock10 = [
    [0, 48, 2, 49, 4, 5, 6, 7, 21, 22, 10, 11, 23, 24, 25, 26],
    [0, 48, 2, 49, 4, 5, 6, 7, 21, 22, 10, 11, 23, 24, 25, 26],
    [16, 48, 2, 49, 4, 5, 6, 7, 21, 22, 10, 11, 23, 24, 25, 26],
  ];

  static const List<List<int>> _combinationBlock11 = [
    [0, 50, 2, 51, 4, 5, 6, 7, 8, 29, 10, 11, 12, 13, 14, 15],
    [0, 50, 2, 51, 4, 5, 6, 7, 8, 29, 10, 11, 12, 13, 14, 15],
    [16, 50, 2, 51, 4, 5, 6, 7, 8, 29, 10, 11, 12, 13, 14, 15],
  ];

  static const List<List<int>> _combinationBlock12 = [
    [0, 53, 2, 54, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
    [0, 53, 2, 54, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
    [16, 53, 2, 54, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
  ];

  static const List<List<int>> _combinationBlock13 = [
    [0, 55, 2, 56, 4, 5, 6, 7, 21, 22, 10, 11, 23, 24, 25, 26],
    [0, 55, 2, 56, 4, 5, 6, 7, 21, 22, 10, 11, 23, 24, 25, 26],
    [16, 55, 2, 56, 4, 5, 6, 7, 21, 22, 10, 11, 23, 24, 25, 26],
  ];

  static const List<List<int>> _combinationBlock14 = [
    [0, 57, 2, 28, 4, 5, 6, 7, 8, 29, 10, 11, 12, 13, 14, 15],
    [0, 57, 2, 28, 4, 5, 6, 7, 8, 29, 10, 11, 12, 13, 14, 15],
    [16, 57, 2, 28, 4, 5, 6, 7, 8, 29, 10, 11, 12, 13, 14, 15],
  ];
}
