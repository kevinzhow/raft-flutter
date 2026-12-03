// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `fitToolbar`.
// ignore_for_file: type=lint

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

/// raft-ui recipe `fitToolbar` (`dist/components/fit-toolbar/fit-toolbar.recipe.mjs`, index.mjs:10033).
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

  static RaftFitToolbarRecipeStyle resolve({
    bool? count,
    bool? scroll,
    bool? pinned,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [count?.toString(), scroll?.toString(), pinned?.toString()],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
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
    [1425, 2163, 2020, 1431, 1897, 1250, 1251, 1246, 1245, 1244],
    [1636, 1425, 2549, 1431, 1897, 1249, 1241],
    [992, 1590],
    [1808, 1589],
    [1240, 1237, 2076, 1243, 1242, 2077, 1241],
    [1241],
    [1864, 1862, 2088, 1869, 1867, 2089],
    [1863, 1868],
    [992, 1866],
    [992, 1861],
    [1808, 1860],
    [1236, 1238, 1241],
    [],
    [1879],
    [1808, 1865],
    [1808, 1247],
    [1425, 2549, 1897, 1499],
    [992],
    [1808, 2286, 1858, 1876],
    [2395, 1894, 691, 1889, 2690, 2555, 2302],
    [1808, 2163, 1426, 805, 2540, 1853],
    [2773, 2162, 1426, 805, 1859, 1854, 1855, 1856, 1857],
    [249, 2645],
    [1636, 2549, 1431, 1897, 1249, 1241, 1425],
    [2773, 2163, 1428],
    [1636, 1431, 1897, 1249, 1241, 938, 2163, 2548, 1658, 804, 1248],
    [172, 2775, 1499, 2529, 1942],
    [1425, 2776, 1897, 1499, 2466],
    [1636, 1431, 1897, 1249, 1241, 2163, 2548, 1658, 804, 1248, 1425],
    [172, 1499, 2529, 1942, 2773, 2163, 1428],
    [1479, 2666],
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
