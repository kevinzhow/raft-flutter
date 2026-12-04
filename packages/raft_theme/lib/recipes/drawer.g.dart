// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `drawer`.
// ignore_for_file: type=lint

import 'recipe_combination_table.dart';
import 'recipe_resolution.dart';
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

/// raft-ui recipe `drawer` (`dist/components/drawer/drawer.recipe.mjs`, index.mjs:3229).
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

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftDrawerRecipeStyle resolve({
    RaftDrawerRecipeSide? side,
    RaftDrawerRecipeAxis? axis,
    bool? snapPoints,
    bool? nested,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots(
      [side?.css, axis?.css, snapPoints?.toString(), nested?.toString()],
      states,
      tokens,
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
  }) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    _classPrefix1,
    _classPrefix5,
    [
      2749,
      1405,
      1417,
      2211,
      1615,
      1616,
      1442,
      2166,
      2188,
      1443,
      1446,
      2536,
      2565,
      1626,
    ],
    _classPrefix6,
    [2418, 1441, 1910, 2813, 2563],
    [2579],
    [2581, 2530, 729, 710, 543],
    [2582],
    [1442, 1446, 1929, 1506, 2481, 2459, 2351, 2694],
    _classPrefix7,
    [2166, 1443],
    [1442, 2166, 1443, 1446, 1929, 2471, 2451, 2345, 2694, 609],
    [2224, 2498, 2481, 2458, 2353],
    [1442, 2797, 1446, 1929, 11, 1508],
    [2698, 2679, 2049, 2694, 1498, 2690, 1491],
    [2698, 2049, 2694, 1498, 2669, 2684],
    _classPrefix8,
    [..._classPrefix1, 521],
    [..._classPrefix8, 521],
    [..._classPrefix9, 529, 536, 1449, 1922, 2797, 2033, 519],
    [..._classPrefix6, 2233, 1701, 2768, 875, 822, 879, 845],
    _classPrefix10,
    [1442, 1443, 1446, 609, 1929, 2694, 2166, 2331, 2471, 2451, 2345],
    [2224, 972, 966, 2471, 2495],
    [1442, 2797, 1929, 1508, 1449, 1450, 1932, 10],
    [2698, 2679, 1498, 2690, 1491, 2188, 2049, 1443, 2694],
    [2698, 1498, 2669, 2684, 2049, 2694],
    [..._classPrefix5, 530, 537, 1300, 2228, 2071, 1919],
    [..._classPrefix6, 2228, 2769, 856, 821, 1706, 874, 844, 881],
    [..._classPrefix11, 2331],
    [..._classPrefix12, 530, 537, 1300, 2228, 2071, 1919, 512],
    [..._classPrefix11, 2332, 1607],
    _classPrefix14,
    [..._classPrefix6, 876],
    [1442, 1446, 1929, 1506, 2481, 2351, 2694, 2456],
    [
      ..._classPrefix9,
      518,
      534,
      541,
      2173,
      1974,
      2549,
      2362,
      529,
      536,
      1449,
      1922,
      2797,
      2033,
      519,
    ],
    [..._classPrefix10, 2456],
    [..._classPrefix14, 530, 537, 1300, 2228, 2071, 1919],
    [
      ..._classPrefix15,
      518,
      534,
      541,
      976,
      2173,
      1974,
      2549,
      519,
      2362,
      530,
      537,
      1300,
      2228,
      2071,
      1919,
      512,
    ],
    _classPrefix16,
    _classPrefix18,
    [
      ..._classPrefix9,
      517,
      535,
      540,
      1973,
      2537,
      2465,
      529,
      536,
      1449,
      1922,
      2797,
      2033,
      519,
    ],
    [..._classPrefix18, 2233, 1701, 2768, 875, 822, 879, 845],
    [..._classPrefix16, 530, 537, 1300, 2228, 2071, 1919],
    [..._classPrefix18, 2228, 2769, 856, 821, 1706, 874, 844, 881],
    [
      ..._classPrefix15,
      517,
      535,
      540,
      2721,
      1973,
      2537,
      519,
      2465,
      530,
      537,
      1300,
      2228,
      2071,
      1919,
      512,
    ],
    [..._classPrefix19, 1950],
    _classPrefix20,
    [
      ..._classPrefix9,
      515,
      533,
      538,
      1950,
      529,
      536,
      1449,
      1922,
      2797,
      2033,
      519,
    ],
    [..._classPrefix20, 2233, 1701, 2768, 875, 822, 879, 845],
    [..._classPrefix19, 530, 537, 1300, 2228, 2071, 1919],
    [..._classPrefix20, 2228, 2769, 856, 821, 1706, 874, 844, 881],
    [..._classPrefix12, 515, 533, 538, 530, 537, 1300, 2228, 2071, 1919, 512],
    [..._classPrefix21, 2514],
    _classPrefix22,
    [
      ..._classPrefix9,
      516,
      532,
      539,
      2514,
      529,
      536,
      1449,
      1922,
      2797,
      2033,
      519,
    ],
    [..._classPrefix22, 2233, 1701, 2768, 875, 822, 879, 845],
    [..._classPrefix21, 530, 537, 1300, 2228, 2071, 1919],
    [..._classPrefix12, 516, 532, 539, 530, 537, 1300, 2228, 2071, 1919, 512],
  ];
  static const List<int> _classPrefix0 = [
    2308,
    2749,
    1406,
    1417,
    1365,
    1238,
    1237,
    1232,
    2211,
    1441,
    1910,
    2813,
    2181,
    2563,
    2630,
  ];
  static const List<int> _classPrefix1 = [..._classPrefix0, 920];
  static const List<int> _classPrefix2 = [
    511,
    514,
    506,
    523,
    531,
    524,
    522,
    525,
    526,
    528,
    527,
    2313,
    2737,
    2304,
    950,
    2743,
    1408,
    1413,
    2804,
    1234,
    1367,
    1365,
    1363,
    1240,
    1237,
    1227,
    1372,
    1302,
    2211,
    1652,
    2417,
    1441,
    2813,
    1442,
    1684,
  ];
  static const List<int> _classPrefix3 = [..._classPrefix2, 1446, 2322];
  static const List<int> _classPrefix4 = [..._classPrefix3, 520];
  static const List<int> _classPrefix5 = [
    ..._classPrefix4,
    513,
    1301,
    927,
    2679,
    2576,
    2522,
    2526,
  ];
  static const List<int> _classPrefix6 = [
    2749,
    1405,
    2211,
    1615,
    1616,
    2511,
    2811,
    2579,
    1006,
    2563,
    703,
    823,
    841,
    869,
    828,
  ];
  static const List<int> _classPrefix7 = [
    1442,
    1443,
    1446,
    1929,
    2481,
    2456,
    2353,
    2694,
    609,
  ];
  static const List<int> _classPrefix8 = [..._classPrefix0, 921];
  static const List<int> _classPrefix9 = [
    ..._classPrefix2,
    2322,
    513,
    1301,
    927,
    2679,
    2576,
    2522,
    2526,
  ];
  static const List<int> _classPrefix10 = [
    1442,
    2164,
    2579,
    1449,
    1926,
    1930,
    1508,
    2488,
    2694,
    954,
    966,
    2469,
    268,
    270,
  ];
  static const List<int> _classPrefix11 = [..._classPrefix7, 2166];
  static const List<int> _classPrefix12 = [
    ..._classPrefix4,
    1301,
    927,
    2679,
    2576,
    2522,
    2526,
  ];
  static const List<int> _classPrefix13 = [
    ..._classPrefix3,
    513,
    1301,
    927,
    2679,
    2576,
    2522,
    2526,
  ];
  static const List<int> _classPrefix14 = [
    ..._classPrefix13,
    518,
    534,
    541,
    976,
    2173,
    1974,
    2549,
    519,
    2362,
  ];
  static const List<int> _classPrefix15 = [
    ..._classPrefix3,
    1301,
    927,
    2679,
    2576,
    2522,
    2526,
  ];
  static const List<int> _classPrefix16 = [
    ..._classPrefix13,
    517,
    535,
    540,
    2721,
    1973,
    2537,
    519,
    2465,
  ];
  static const List<int> _classPrefix17 = [..._classPrefix6, 2312];
  static const List<int> _classPrefix18 = [..._classPrefix17, 840];
  static const List<int> _classPrefix19 = [..._classPrefix5, 515, 533, 538];
  static const List<int> _classPrefix20 = [..._classPrefix17, 865];
  static const List<int> _classPrefix21 = [..._classPrefix5, 516, 532, 539];
  static const List<int> _classPrefix22 = [..._classPrefix6, 857];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const _combos = RaftRecipeCombinationTable(135, [
    RaftRecipeCombinationColumn(
      [(stride: 3, options: 3), (stride: 1, options: 3)],
      [0, 0, 16, 17, 17, 18, 0, 0, 16],
    ),
    RaftRecipeCombinationColumn(
      [
        (stride: 27, options: 5),
        (stride: 9, options: 3),
        (stride: 3, options: 3),
      ],
      [
        1,
        1,
        1,
        19,
        19,
        19,
        27,
        30,
        27,
        32,
        32,
        32,
        35,
        35,
        35,
        37,
        38,
        37,
        39,
        39,
        39,
        41,
        41,
        41,
        43,
        45,
        43,
        46,
        46,
        46,
        48,
        48,
        48,
        50,
        52,
        50,
        53,
        53,
        53,
        55,
        55,
        55,
        57,
        58,
        57,
      ],
    ),
    RaftRecipeCombinationColumn([], [2]),
    RaftRecipeCombinationColumn(
      [(stride: 27, options: 5), (stride: 9, options: 3)],
      [3, 20, 28, 33, 20, 28, 40, 42, 44, 47, 49, 51, 54, 56, 28],
    ),
    RaftRecipeCombinationColumn([], [4]),
    RaftRecipeCombinationColumn([], [5]),
    RaftRecipeCombinationColumn([], [6]),
    RaftRecipeCombinationColumn([], [7]),
    RaftRecipeCombinationColumn(
      [(stride: 27, options: 5), (stride: 9, options: 3)],
      [8, 21, 8, 34, 36, 34, 8, 21, 8, 8, 21, 8, 8, 21, 8],
    ),
    RaftRecipeCombinationColumn(
      [(stride: 9, options: 3), (stride: 3, options: 3)],
      [9, 9, 9, 22, 22, 22, 29, 31, 29],
    ),
    RaftRecipeCombinationColumn([], [10]),
    RaftRecipeCombinationColumn([], [11]),
    RaftRecipeCombinationColumn([(stride: 9, options: 3)], [12, 23, 12]),
    RaftRecipeCombinationColumn([(stride: 9, options: 3)], [13, 24, 13]),
    RaftRecipeCombinationColumn([(stride: 9, options: 3)], [14, 25, 14]),
    RaftRecipeCombinationColumn([(stride: 9, options: 3)], [15, 26, 15]),
  ]);
}
