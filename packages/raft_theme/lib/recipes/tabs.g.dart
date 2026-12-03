// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `tabs`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `variant` axis of `tabs` (default `default`).
enum RaftTabsRecipeVariant {
  default_('default'),
  underline('underline');

  const RaftTabsRecipeVariant(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// `placement` axis of `tabs` (default `top`).
enum RaftTabsRecipePlacement {
  top('top'),
  bottom('bottom'),
  left('left'),
  right('right');

  const RaftTabsRecipePlacement(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftTabsRecipe].
class RaftTabsRecipeStyle {
  const RaftTabsRecipeStyle({
    required this.root,
    required this.list,
    required this.background,
    required this.tab,
    required this.content,
    required this.label,
    required this.panel,
    required this.indicator,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `list`.
  final RaftSlotStyle list;

  /// Slot `background`.
  final RaftSlotStyle background;

  /// Slot `tab`.
  final RaftSlotStyle tab;

  /// Slot `content`.
  final RaftSlotStyle content;

  /// Slot `label`.
  final RaftSlotStyle label;

  /// Slot `panel`.
  final RaftSlotStyle panel;

  /// Slot `indicator`.
  final RaftSlotStyle indicator;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'list': list,
    'background': background,
    'tab': tab,
    'content': content,
    'label': label,
    'panel': panel,
    'indicator': indicator,
  };
}

/// raft-ui recipe `tabs` (`dist/components/tabs/tabs.mjs`, index.mjs:20099).
///
/// Used by: SortableTabsList, SortableTabsTab, Tabs, TabsLabel, TabsList, TabsPanel, TabsTab.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftTabsRecipe {
  static const String recipeName = 'tabs';
  static const List<String> slotNames = [
    'root',
    'list',
    'background',
    'tab',
    'content',
    'label',
    'panel',
    'indicator',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('variant', ['default', 'underline'], 'default', false),
    RaftRecipeAxis(
      'placement',
      ['top', 'bottom', 'left', 'right'],
      'top',
      false,
    ),
  ];

  static RaftTabsRecipeStyle resolve({
    RaftTabsRecipeVariant? variant,
    RaftTabsRecipePlacement? placement,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [variant?.css, placement?.css],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return RaftTabsRecipeStyle(
      root: s[0],
      list: s[1],
      background: s[2],
      tab: s[3],
      content: s[4],
      label: s[5],
      panel: s[6],
      indicator: s[7],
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
    [2775],
    [..._classPrefix1, 1897, 2304, 2307, 1118],
    [1808],
    [
      ..._classPrefix3,
      1902,
      1490,
      2513,
      942,
      964,
      2454,
      738,
      714,
      1817,
      697,
      1153,
      1150,
      1156,
      1168,
      1160,
      1161,
      1143,
      1203,
    ],
    [2484, 2797, 1879, 1897, 1499],
    [],
    [2297],
    [2775, 1425, 1429],
    [..._classPrefix4, 1897, 2304, 2307, 1118],
    [2775, 1425, 1899],
    [..._classPrefix1, 1429, 1900, 2305, 2306, 1119],
    [
      ..._classPrefix3,
      1490,
      2513,
      942,
      964,
      2454,
      738,
      714,
      1817,
      697,
      1153,
      1150,
      1156,
      1168,
      1160,
      1161,
      1143,
      1203,
      1906,
    ],
    [2297, 2163, 1426],
    [..._classPrefix4, 1429, 1900, 2305, 2306, 1119],
    [..._classPrefix5, 1897, 2304, 2307, 1118],
    [..._classPrefix7, 1163],
    [..._classPrefix5, 2287, 1897, 2304, 2307, 1118],
    [..._classPrefix7, 1164],
    [..._classPrefix0, 1429, 1900, 2305, 2306, 1119, 1487, 957, 955],
    [..._classPrefix8, 1162],
    [..._classPrefix0, 2287, 1429, 1900, 2305, 2306, 1119, 1487, 951, 955],
    [..._classPrefix8, 1165],
  ];
  static const List<int> _classPrefix0 = [
    2484,
    1895,
    1425,
    2776,
    2020,
    2308,
    2779,
    2532,
    248,
    1942,
  ];
  static const List<int> _classPrefix1 = [..._classPrefix0, 1488];
  static const List<int> _classPrefix2 = [
    2484,
    1895,
    1425,
    2549,
    997,
    2700,
    2533,
    602,
    1897,
  ];
  static const List<int> _classPrefix3 = [
    ..._classPrefix2,
    2779,
    2297,
    1058,
    1017,
    1481,
    2637,
    1482,
    2653,
    2708,
    1389,
    1400,
    723,
    729,
    1464,
    468,
    470,
    486,
    456,
    1209,
    1211,
    1690,
    2084,
  ];
  static const List<int> _classPrefix4 = [..._classPrefix1, 2287];
  static const List<int> _classPrefix5 = [..._classPrefix0, 1495];
  static const List<int> _classPrefix6 = [
    ..._classPrefix2,
    1490,
    2779,
    2297,
    1058,
    1017,
    1481,
    2637,
    1482,
    2653,
    2708,
    1389,
    1400,
    723,
    729,
    1464,
    468,
    470,
    486,
    456,
    1209,
    1211,
  ];
  static const List<int> _classPrefix7 = [
    ..._classPrefix6,
    1677,
    1902,
    2518,
    941,
    934,
    2448,
    739,
    712,
    1830,
    701,
    1167,
  ];
  static const List<int> _classPrefix8 = [
    ..._classPrefix6,
    2518,
    941,
    934,
    739,
    712,
    1830,
    701,
    1167,
    1906,
    1691,
    2456,
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 2],
    [7, 8, 2, 3, 4, 5, 6, 2],
    [9, 10, 2, 11, 4, 5, 12, 2],
    [9, 13, 2, 11, 4, 5, 12, 2],
    [0, 14, 2, 15, 4, 5, 6, 2],
    [7, 16, 2, 17, 4, 5, 6, 2],
    [9, 18, 2, 19, 4, 5, 12, 2],
    [9, 20, 2, 21, 4, 5, 12, 2],
  ];
}
