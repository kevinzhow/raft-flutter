// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `fitToolbar`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftFitToolbarRecipe].
class RaftFitToolbarRecipeStyle {
  const RaftFitToolbarRecipeStyle({
    required this.root,
    required this.group,
    required this.full,
    required this.short,
    required this.button,
    required this.split,
    required this.splitMain,
    required this.label,
    required this.icon,
    required this.fullIcon,
    required this.collapsedIcon,
    required this.picker,
    required this.pickerValue,
    required this.chevron,
    required this.plus,
    required this.more,
    required this.scroller,
    required this.scrollContent,
    required this.end,
    required this.search,
    required this.searchButton,
    required this.searchSizer,
    required this.searchSpacer,
    required this.searchField,
    required this.searchInput,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `group`.
  final RaftSlotStyle group;

  /// Slot `full`.
  final RaftSlotStyle full;

  /// Slot `short`.
  final RaftSlotStyle short;

  /// Slot `button`.
  final RaftSlotStyle button;

  /// Slot `split`.
  final RaftSlotStyle split;

  /// Slot `splitMain`.
  final RaftSlotStyle splitMain;

  /// Slot `label`.
  final RaftSlotStyle label;

  /// Slot `icon`.
  final RaftSlotStyle icon;

  /// Slot `fullIcon`.
  final RaftSlotStyle fullIcon;

  /// Slot `collapsedIcon`.
  final RaftSlotStyle collapsedIcon;

  /// Slot `picker`.
  final RaftSlotStyle picker;

  /// Slot `pickerValue`.
  final RaftSlotStyle pickerValue;

  /// Slot `chevron`.
  final RaftSlotStyle chevron;

  /// Slot `plus`.
  final RaftSlotStyle plus;

  /// Slot `more`.
  final RaftSlotStyle more;

  /// Slot `scroller`.
  final RaftSlotStyle scroller;

  /// Slot `scrollContent`.
  final RaftSlotStyle scrollContent;

  /// Slot `end`.
  final RaftSlotStyle end;

  /// Slot `search`.
  final RaftSlotStyle search;

  /// Slot `searchButton`.
  final RaftSlotStyle searchButton;

  /// Slot `searchSizer`.
  final RaftSlotStyle searchSizer;

  /// Slot `searchSpacer`.
  final RaftSlotStyle searchSpacer;

  /// Slot `searchField`.
  final RaftSlotStyle searchField;

  /// Slot `searchInput`.
  final RaftSlotStyle searchInput;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'group': group,
    'full': full,
    'short': short,
    'button': button,
    'split': split,
    'splitMain': splitMain,
    'label': label,
    'icon': icon,
    'fullIcon': fullIcon,
    'collapsedIcon': collapsedIcon,
    'picker': picker,
    'pickerValue': pickerValue,
    'chevron': chevron,
    'plus': plus,
    'more': more,
    'scroller': scroller,
    'scrollContent': scrollContent,
    'end': end,
    'search': search,
    'searchButton': searchButton,
    'searchSizer': searchSizer,
    'searchSpacer': searchSpacer,
    'searchField': searchField,
    'searchInput': searchInput,
  };
}

/// raft-ui recipe `fitToolbar` (`dist/components/fit-toolbar/fit-toolbar.recipe.mjs`, index.mjs:10821).
///
/// Used by: FitToolbar, FitToolbarButton, FitToolbarGroup, FitToolbarMore, FitToolbarPicker, FitToolbarSearch, FitToolbarSplitButton.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftFitToolbarRecipe {
  static const String recipeName = 'fitToolbar';
  static const List<String> slotNames = [
    'root',
    'group',
    'full',
    'short',
    'button',
    'split',
    'splitMain',
    'label',
    'icon',
    'fullIcon',
    'collapsedIcon',
    'picker',
    'pickerValue',
    'chevron',
    'plus',
    'more',
    'scroller',
    'scrollContent',
    'end',
    'search',
    'searchButton',
    'searchSizer',
    'searchSpacer',
    'searchField',
    'searchInput',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('count', ['true', 'false'], null, true),
    RaftRecipeAxis('scroll', ['true', 'false'], null, true),
    RaftRecipeAxis('pinned', ['true', 'false'], null, true),
  ];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftFitToolbarRecipeStyle resolve({
    bool? count,
    bool? scroll,
    bool? pinned,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots(
      [count?.toString(), scroll?.toString(), pinned?.toString()],
      states,
      tokens,
    );
    return RaftFitToolbarRecipeStyle(
      root: s[0],
      group: s[1],
      full: s[2],
      short: s[3],
      button: s[4],
      split: s[5],
      splitMain: s[6],
      label: s[7],
      icon: s[8],
      fullIcon: s[9],
      collapsedIcon: s[10],
      picker: s[11],
      pickerValue: s[12],
      chevron: s[13],
      plus: s[14],
      more: s[15],
      scroller: s[16],
      scrollContent: s[17],
      end: s[18],
      search: s[19],
      searchButton: s[20],
      searchSizer: s[21],
      searchSpacer: s[22],
      searchField: s[23],
      searchInput: s[24],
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
    [1442, 2188, 2046, 1448, 1926, 1265, 1266, 1261, 1260, 1259],
    [1657, 1442, 2579, 1448, 1926, 1264, 1256],
    [1003, 1609],
    [1832, 1608],
    [1255, 1252, 2099, 1258, 1257, 2100, 1256],
    [1256],
    [1893, 1891, 2111, 1898, 1896, 2112],
    [1892, 1897],
    [1003, 1895],
    [1003, 1890],
    [1832, 1889],
    [1251, 1253, 1256],
    [],
    [1908],
    [1832, 1894],
    [1832, 1262],
    [1442, 2579, 1926, 1516],
    [1003],
    [1832, 2311, 1887, 1905],
    [2418, 1923, 697, 1918, 2722, 2586, 2327],
    [1832, 2188, 1443, 816, 2570, 1882],
    [2794, 2187, 1443, 816, 1888, 1883, 1884, 1885, 1886],
    [256, 2676],
    [1657, 2579, 1448, 1926, 1264, 1256, 1442],
    [2794, 2188, 1445],
    [1657, 1448, 1926, 1264, 1256, 949, 2188, 2578, 1679, 815, 1263],
    [179, 2797, 1516, 2557, 1965],
    [1442, 2798, 1926, 1516, 2491],
    [1657, 1448, 1926, 1264, 1256, 2188, 2578, 1679, 815, 1263, 1442],
    [179, 1516, 2557, 1965, 2794, 2188, 1445],
    [1496, 2697],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    ..._combinationBlock1,
    ..._combinationBlock2,
    [
      0,
      25,
      2,
      3,
      4,
      5,
      6,
      7,
      8,
      9,
      10,
      11,
      30,
      13,
      14,
      15,
      26,
      27,
      16,
      17,
      18,
      19,
      20,
      21,
      22,
    ],
    [
      0,
      28,
      2,
      3,
      4,
      5,
      6,
      7,
      8,
      9,
      10,
      11,
      30,
      13,
      14,
      15,
      29,
      27,
      16,
      17,
      18,
      19,
      20,
      21,
      22,
    ],
    [
      0,
      25,
      2,
      3,
      4,
      5,
      6,
      7,
      8,
      9,
      10,
      11,
      30,
      13,
      14,
      15,
      26,
      27,
      16,
      17,
      18,
      19,
      20,
      21,
      22,
    ],
    ..._combinationBlock2,
    ..._combinationBlock1,
  ];

  static const List<List<int>> _combinationBlock0 = [
    [
      0,
      1,
      2,
      3,
      4,
      5,
      6,
      7,
      8,
      9,
      10,
      11,
      12,
      13,
      14,
      15,
      12,
      12,
      16,
      17,
      18,
      19,
      20,
      21,
      22,
    ],
    [
      0,
      23,
      2,
      3,
      4,
      5,
      6,
      7,
      8,
      9,
      10,
      11,
      12,
      13,
      14,
      15,
      24,
      12,
      16,
      17,
      18,
      19,
      20,
      21,
      22,
    ],
    [
      0,
      1,
      2,
      3,
      4,
      5,
      6,
      7,
      8,
      9,
      10,
      11,
      12,
      13,
      14,
      15,
      12,
      12,
      16,
      17,
      18,
      19,
      20,
      21,
      22,
    ],
  ];

  static const List<List<int>> _combinationBlock1 = [
    ..._combinationBlock0,
    [
      0,
      25,
      2,
      3,
      4,
      5,
      6,
      7,
      8,
      9,
      10,
      11,
      12,
      13,
      14,
      15,
      26,
      27,
      16,
      17,
      18,
      19,
      20,
      21,
      22,
    ],
    [
      0,
      28,
      2,
      3,
      4,
      5,
      6,
      7,
      8,
      9,
      10,
      11,
      12,
      13,
      14,
      15,
      29,
      27,
      16,
      17,
      18,
      19,
      20,
      21,
      22,
    ],
    [
      0,
      25,
      2,
      3,
      4,
      5,
      6,
      7,
      8,
      9,
      10,
      11,
      12,
      13,
      14,
      15,
      26,
      27,
      16,
      17,
      18,
      19,
      20,
      21,
      22,
    ],
    ..._combinationBlock0,
  ];

  static const List<List<int>> _combinationBlock2 = [
    [
      0,
      1,
      2,
      3,
      4,
      5,
      6,
      7,
      8,
      9,
      10,
      11,
      30,
      13,
      14,
      15,
      12,
      12,
      16,
      17,
      18,
      19,
      20,
      21,
      22,
    ],
    [
      0,
      23,
      2,
      3,
      4,
      5,
      6,
      7,
      8,
      9,
      10,
      11,
      30,
      13,
      14,
      15,
      24,
      12,
      16,
      17,
      18,
      19,
      20,
      21,
      22,
    ],
    [
      0,
      1,
      2,
      3,
      4,
      5,
      6,
      7,
      8,
      9,
      10,
      11,
      30,
      13,
      14,
      15,
      12,
      12,
      16,
      17,
      18,
      19,
      20,
      21,
      22,
    ],
  ];
}
