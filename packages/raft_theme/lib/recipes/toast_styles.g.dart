// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `toastStyles`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `placement` axis of `toastStyles` (default `bottom-center`).
enum RaftToastRecipePlacement {
  bottomCenter('bottom-center'),
  bottomRight('bottom-right'),
  topCenter('top-center'),
  topRight('top-right'),
  none('none');

  const RaftToastRecipePlacement(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// `strategy` axis of `toastStyles` (default `fixed`).
enum RaftToastRecipeStrategy {
  fixed('fixed'),
  absolute('absolute');

  const RaftToastRecipeStrategy(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// `layout` axis of `toastStyles` (default `stacked`).
enum RaftToastRecipeLayout {
  stacked('stacked'),
  inline('inline');

  const RaftToastRecipeLayout(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftToastRecipe].
class RaftToastRecipeStyle {
  const RaftToastRecipeStyle({
    required this.viewport,
    required this.positioner,
    required this.root,
    required this.content,
    required this.icon,
    required this.body,
    required this.title,
    required this.description,
    required this.actions,
    required this.progress,
    required this.close,
    required this.arrow,
  });

  /// Slot `viewport`.
  final RaftSlotStyle viewport;

  /// Slot `positioner`.
  final RaftSlotStyle positioner;

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `content`.
  final RaftSlotStyle content;

  /// Slot `icon`.
  final RaftSlotStyle icon;

  /// Slot `body`.
  final RaftSlotStyle body;

  /// Slot `title`.
  final RaftSlotStyle title;

  /// Slot `description`.
  final RaftSlotStyle description;

  /// Slot `actions`.
  final RaftSlotStyle actions;

  /// Slot `progress`.
  final RaftSlotStyle progress;

  /// Slot `close`.
  final RaftSlotStyle close;

  /// Slot `arrow`.
  final RaftSlotStyle arrow;

  Map<String, RaftSlotStyle> get slots => {
    'viewport': viewport,
    'positioner': positioner,
    'root': root,
    'content': content,
    'icon': icon,
    'body': body,
    'title': title,
    'description': description,
    'actions': actions,
    'progress': progress,
    'close': close,
    'arrow': arrow,
  };
}

/// raft-ui recipe `toastStyles` (`dist/components/toast/toast.mjs`, index.mjs:20245).
///
/// Used by: ToastActions, ToastArrow, ToastBody, ToastClose, ToastContent, ToastDescription, ToastIcon, ToastPositioner, ToastProgress, ToastRoot, ToastTitle, ToastViewport.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftToastRecipe {
  static const String recipeName = 'toastStyles';
  static const List<String> slotNames = [
    'viewport',
    'positioner',
    'root',
    'content',
    'icon',
    'body',
    'title',
    'description',
    'actions',
    'progress',
    'close',
    'arrow',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis(
      'placement',
      ['bottom-center', 'bottom-right', 'top-center', 'top-right', 'none'],
      'bottom-center',
      false,
    ),
    RaftRecipeAxis('strategy', ['fixed', 'absolute'], 'fixed', false),
    RaftRecipeAxis('layout', ['stacked', 'inline'], 'stacked', false),
  ];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftToastRecipeStyle resolve({
    RaftToastRecipePlacement? placement,
    RaftToastRecipeStrategy? strategy,
    RaftToastRecipeLayout? layout,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots(
      [placement?.css, strategy?.css, layout?.css],
      states,
      tokens,
    );
    return RaftToastRecipeStyle(
      viewport: s[0],
      positioner: s[1],
      root: s[2],
      content: s[3],
      icon: s[4],
      body: s[5],
      title: s[6],
      description: s[7],
      actions: s[8],
      progress: s[9],
      close: s[10],
      arrow: s[11],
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
    [..._classPrefix0, 1441],
    [1924, 2807, 2322, 1182, 1183],
    [
      ..._classPrefix1,
      697,
      1919,
      977,
      2228,
      1695,
      2315,
      2807,
      861,
      823,
      851,
      877,
      847,
      841,
      598,
      2738,
      1243,
      1244,
      1369,
      372,
      1230,
      1229,
      1228,
      1231,
      411,
      412,
      1871,
      1872,
      1879,
      1877,
      1878,
      1876,
      1875,
      1874,
      1873,
      661,
      660,
      2798,
      2046,
    ],
    [
      2511,
      1532,
      1537,
      1926,
      2327,
      373,
      374,
      260,
      261,
      262,
      263,
      258,
      259,
      2749,
      1406,
      1414,
      2211,
      1524,
      1530,
      2481,
      2495,
      1498,
      2669,
      602,
      603,
      604,
      1268,
      1267,
      375,
    ],
    [1442, 1731, 2776, 2579, 1926, 1931, 473, 477],
    [2188],
    [1962, 2754, 2669, 1497, 2686],
    [1962, 2669, 2687],
    [1442, 1926, 1932, 1511],
    [2418, 697, 1719, 2317, 770, 1639, 1630, 2208, 2209, 1920, 979, 2534, 911],
    [
      1908,
      1926,
      1931,
      2318,
      2323,
      2325,
      1400,
      1397,
      2511,
      1911,
      2309,
      2616,
      2579,
      2801,
      1018,
      952,
      945,
      2335,
      2577,
      1498,
      2669,
      1491,
      2686,
      1378,
      2757,
      2264,
      729,
      717,
      723,
      758,
      735,
      698,
      1466,
      1468,
      477,
    ],
    [
      2418,
      1442,
      1127,
      1093,
      1092,
      1116,
      1113,
      1121,
      1123,
      1110,
      1103,
      1100,
      1102,
    ],
    [..._classPrefix1, 2511, 2228, 2798, 2043, 2328, 2314, 1368, 1241, 64],
    [..._classPrefix0, 697],
    [2418, 1924, 2821, 2792, 2322, 984, 2518, 1441],
    [2418, 1924, 2821, 2792, 2322, 984, 2518, 697],
    [..._classPrefix2, 1441],
    [..._classPrefix2, 697],
    [2418, 1924, 2821, 2792, 2322, 2729, 2518, 1441],
    [2418, 1924, 2821, 2792, 2322, 2729, 2518, 697],
    [2418, 1924, 2821, 2792, 2322, 1003, 1441],
    [2418, 1924, 2821, 2792, 2322, 1003, 697],
  ];
  static const List<int> _classPrefix0 = [
    2418,
    1924,
    2821,
    2792,
    2322,
    984,
    1953,
    191,
  ];
  static const List<int> _classPrefix1 = [
    1676,
    2417,
    2565,
    2318,
    2323,
    2325,
    600,
    599,
    597,
    601,
    605,
    2744,
    1407,
    1414,
    1298,
    1365,
    1237,
    2211,
    2539,
    926,
    2686,
    2576,
    1466,
    1467,
  ];
  static const List<int> _classPrefix2 = [
    2418,
    1924,
    2821,
    2792,
    2322,
    2729,
    1953,
    191,
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 1, 12, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 12, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [14, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [14, 1, 12, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 12, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 12, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [17, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [17, 1, 12, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [18, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [18, 1, 12, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [19, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [19, 1, 12, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [20, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [20, 1, 12, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [21, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [21, 1, 12, 3, 4, 5, 6, 7, 8, 9, 10, 11],
  ];
}
