// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `tabs`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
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

/// raft-ui recipe `tabs` (`dist/components/tabs/tabs.mjs`, index.mjs:20858).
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

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftTabsRecipeStyle resolve({
    RaftTabsRecipeVariant? variant,
    RaftTabsRecipePlacement? placement,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots(
      [variant?.css, placement?.css],
      states,
      tokens,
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
  }) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [2797],
    [..._classPrefix1, 1926, 2329, 2332, 1130, 2559],
    [1832],
    [
      ..._classPrefix3,
      1931,
      1507,
      2540,
      953,
      975,
      2479,
      745,
      720,
      1841,
      702,
      1165,
      1162,
      1168,
      1180,
      1172,
      1173,
      1484,
      1481,
      1155,
      1217,
    ],
    [2511, 2819, 1908, 1926, 1516],
    [],
    [2322],
    [2797, 1442, 1446],
    [..._classPrefix4, 1926, 2329, 2332, 1130, 2559],
    [2797, 1442, 1928],
    [..._classPrefix1, 1446, 1929, 2330, 2331, 1131],
    [
      ..._classPrefix3,
      1507,
      2540,
      953,
      975,
      2479,
      745,
      720,
      1841,
      702,
      1165,
      1162,
      1168,
      1180,
      1172,
      1173,
      1484,
      1481,
      1155,
      1217,
      1935,
    ],
    [2322, 2188, 1443],
    [..._classPrefix4, 1446, 1929, 2330, 2331, 1131],
    [..._classPrefix5, 1926, 2329, 2332, 1130, 177, 2478, 2037, 2558],
    [..._classPrefix7, 1175, 1432, 1938, 853, 819],
    [..._classPrefix5, 2312, 1926, 2329, 2332, 1130, 177, 2478, 2037, 2558],
    [..._classPrefix7, 1176, 1432, 1938, 853, 819],
    [..._classPrefix8, 1446, 1929, 2330, 2331, 1131, 1504, 968, 966],
    [..._classPrefix9, 1174],
    [..._classPrefix8, 2312, 1446, 1929, 2330, 2331, 1131, 1504, 962, 966],
    [..._classPrefix9, 1177],
  ];
  static const List<int> _classPrefix0 = [
    2511,
    1924,
    1442,
    2798,
    2333,
    2801,
    2562,
    255,
    1965,
  ];
  static const List<int> _classPrefix1 = [
    ..._classPrefix0,
    1505,
    168,
    2336,
    2038,
  ];
  static const List<int> _classPrefix2 = [
    2511,
    1924,
    1442,
    2579,
    1008,
    2732,
    2563,
    607,
    1926,
  ];
  static const List<int> _classPrefix3 = [
    ..._classPrefix2,
    2801,
    2322,
    1070,
    1029,
    1498,
    2669,
    1499,
    2684,
    729,
    735,
    471,
    473,
    489,
    459,
    1223,
    1225,
    1728,
  ];
  static const List<int> _classPrefix4 = [..._classPrefix1, 2312];
  static const List<int> _classPrefix5 = [..._classPrefix0, 1512];
  static const List<int> _classPrefix6 = [
    ..._classPrefix2,
    1507,
    2801,
    2322,
    1070,
    1029,
    1498,
    2669,
    1499,
    2684,
    729,
    735,
    471,
    473,
    489,
    459,
    1223,
    1225,
  ];
  static const List<int> _classPrefix7 = [
    ..._classPrefix6,
    1700,
    1931,
    2545,
    952,
    945,
    2473,
    746,
    718,
    862,
    823,
    868,
    841,
    1460,
    1461,
    1854,
    706,
    1179,
  ];
  static const List<int> _classPrefix8 = [
    2511,
    1924,
    1442,
    2798,
    2046,
    2333,
    2801,
    2562,
    255,
    1965,
  ];
  static const List<int> _classPrefix9 = [
    ..._classPrefix6,
    2545,
    952,
    945,
    746,
    718,
    862,
    823,
    868,
    841,
    1460,
    1461,
    1854,
    706,
    1179,
    1935,
    1714,
    2481,
    850,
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
