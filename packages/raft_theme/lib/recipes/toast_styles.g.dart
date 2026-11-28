// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `toastStyles`.
// ignore_for_file: type=lint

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

/// raft-ui recipe `toastStyles` (`dist/components/toast/toast.mjs`, index.mjs:19552).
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

  static RaftToastRecipeStyle resolve({
    RaftToastRecipePlacement? placement,
    RaftToastRecipeStrategy? strategy,
    RaftToastRecipeLayout? layout,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [placement?.css, strategy?.css, layout?.css],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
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
    [2395, 1895, 2799, 2771, 2297, 973, 1930, 184, 1424],
    [1895, 2785, 2297, 1170, 1171],
    [
      1655,
      2394,
      2535,
      2293,
      2298,
      2300,
      595,
      594,
      592,
      596,
      600,
      2721,
      1392,
      1399,
      1283,
      1349,
      1223,
      2185,
      2512,
      915,
      2655,
      2546,
      1449,
      1450,
      691,
      1890,
      966,
      2202,
      1672,
      2290,
      2785,
      849,
      811,
      840,
      865,
      837,
      829,
      593,
      2706,
      1229,
      1230,
      1353,
      367,
      1216,
      1215,
      1214,
      1217,
      409,
      410,
      1843,
      1844,
      1851,
      1849,
      1850,
      1848,
      1847,
      1846,
      1845,
      655,
      654,
      2776,
      2020,
    ],
    [
      2484,
      1514,
      1519,
      1897,
      2302,
      368,
      369,
      253,
      254,
      255,
      256,
      251,
      252,
      2726,
      1391,
      1399,
      2185,
      1506,
      1512,
      2456,
      2470,
      1481,
      2637,
      597,
      598,
      599,
      1253,
      1252,
      370,
    ],
    [1425, 1708, 2753, 2549, 1897, 1902, 470, 474],
    [2163],
    [1939, 2731, 2637, 1480, 2655],
    [1939, 2637, 2656],
    [1425, 1897, 1903, 1494],
    [2395, 691, 1696, 2292, 763, 1618, 1610, 2182, 2183, 1891, 968, 2507, 900],
    [
      1879,
      1897,
      1902,
      2293,
      2298,
      2300,
      2711,
      1390,
      1384,
      1381,
      2484,
      1882,
      2284,
      2585,
      2549,
      2779,
      941,
      934,
      2310,
      2547,
      1481,
      2637,
      1474,
      2655,
      1362,
      2734,
      2239,
      723,
      711,
      717,
      751,
      729,
      692,
      1449,
      1451,
      474,
    ],
    [
      2395,
      1425,
      1115,
      1081,
      1080,
      1104,
      1101,
      1109,
      1111,
      1098,
      1091,
      1088,
      1090,
    ],
    [
      1655,
      2394,
      2535,
      2293,
      2298,
      2300,
      595,
      594,
      592,
      596,
      600,
      2721,
      1392,
      1399,
      1283,
      1349,
      1223,
      2185,
      2512,
      915,
      2655,
      2546,
      1449,
      1450,
      2484,
      2202,
      2776,
      2017,
      2303,
      2289,
      1352,
      1227,
      64,
    ],
    [2395, 1895, 2799, 2771, 2297, 973, 1930, 184, 691],
    [2395, 1895, 2799, 2771, 2297, 973, 2491, 1424],
    [2395, 1895, 2799, 2771, 2297, 973, 2491, 691],
    [2395, 1895, 2799, 2771, 2297, 2697, 1930, 184, 1424],
    [2395, 1895, 2799, 2771, 2297, 2697, 1930, 184, 691],
    [2395, 1895, 2799, 2771, 2297, 2697, 2491, 1424],
    [2395, 1895, 2799, 2771, 2297, 2697, 2491, 691],
    [2395, 1895, 2799, 2771, 2297, 992, 1424],
    [2395, 1895, 2799, 2771, 2297, 992, 691],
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
