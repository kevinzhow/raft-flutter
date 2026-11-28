// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `combobox`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `inputOwner` axis of `combobox`.
enum RaftComboboxRecipeInputOwner {
  group('group'),
  control('control');

  const RaftComboboxRecipeInputOwner(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftComboboxRecipe].
class RaftComboboxRecipeStyle {
  const RaftComboboxRecipeStyle({
    required this.trigger,
    required this.triggerCount,
    required this.triggerIndicator,
    required this.control,
    required this.inputGroup,
    required this.input,
    required this.positioner,
    required this.content,
    required this.header,
    required this.separator,
    required this.listFrame,
    required this.list,
    required this.item,
    required this.itemIndicator,
    required this.label,
    required this.clear,
    required this.empty,
    required this.groupLabel,
    required this.chips,
    required this.chip,
    required this.chipRemove,
  });

  /// Slot `trigger`.
  final RaftSlotStyle trigger;

  /// Slot `triggerCount`.
  final RaftSlotStyle triggerCount;

  /// Slot `triggerIndicator`.
  final RaftSlotStyle triggerIndicator;

  /// Slot `control`.
  final RaftSlotStyle control;

  /// Slot `inputGroup`.
  final RaftSlotStyle inputGroup;

  /// Slot `input`.
  final RaftSlotStyle input;

  /// Slot `positioner`.
  final RaftSlotStyle positioner;

  /// Slot `content`.
  final RaftSlotStyle content;

  /// Slot `header`.
  final RaftSlotStyle header;

  /// Slot `separator`.
  final RaftSlotStyle separator;

  /// Slot `listFrame`.
  final RaftSlotStyle listFrame;

  /// Slot `list`.
  final RaftSlotStyle list;

  /// Slot `item`.
  final RaftSlotStyle item;

  /// Slot `itemIndicator`.
  final RaftSlotStyle itemIndicator;

  /// Slot `label`.
  final RaftSlotStyle label;

  /// Slot `clear`.
  final RaftSlotStyle clear;

  /// Slot `empty`.
  final RaftSlotStyle empty;

  /// Slot `groupLabel`.
  final RaftSlotStyle groupLabel;

  /// Slot `chips`.
  final RaftSlotStyle chips;

  /// Slot `chip`.
  final RaftSlotStyle chip;

  /// Slot `chipRemove`.
  final RaftSlotStyle chipRemove;

  Map<String, RaftSlotStyle> get slots => {
    'trigger': trigger,
    'triggerCount': triggerCount,
    'triggerIndicator': triggerIndicator,
    'control': control,
    'inputGroup': inputGroup,
    'input': input,
    'positioner': positioner,
    'content': content,
    'header': header,
    'separator': separator,
    'listFrame': listFrame,
    'list': list,
    'item': item,
    'itemIndicator': itemIndicator,
    'label': label,
    'clear': clear,
    'empty': empty,
    'groupLabel': groupLabel,
    'chips': chips,
    'chip': chip,
    'chipRemove': chipRemove,
  };
}

/// raft-ui recipe `combobox` (`dist/components/combobox/combobox.mjs`, index.mjs:8781).
///
/// Used by: ComboboxChip, ComboboxChipRemove, ComboboxChips, ComboboxClear, ComboboxContent, ComboboxControl, ComboboxEmpty, ComboboxGroupLabel, ComboboxHeader, ComboboxInput, ComboboxInputGroup, ComboboxItem, ComboboxItemIndicator, ComboboxLabel, ComboboxList, ComboboxPopup, ComboboxSeparator, ComboboxTrigger, ComboboxTriggerCount, ComboboxTriggerIndicator.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftComboboxRecipe {
  static const String recipeName = 'combobox';
  static const List<String> slotNames = [
    'trigger',
    'triggerCount',
    'triggerIndicator',
    'control',
    'inputGroup',
    'input',
    'positioner',
    'content',
    'header',
    'separator',
    'listFrame',
    'list',
    'item',
    'itemIndicator',
    'label',
    'clear',
    'empty',
    'groupLabel',
    'chips',
    'chip',
    'chipRemove',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('inputOwner', ['group', 'control'], null, true),
  ];

  static RaftComboboxRecipeStyle resolve({
    RaftComboboxRecipeInputOwner? inputOwner,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [inputOwner?.css],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return RaftComboboxRecipeStyle(
      trigger: s[0],
      triggerCount: s[1],
      triggerIndicator: s[2],
      control: s[3],
      inputGroup: s[4],
      input: s[5],
      positioner: s[6],
      content: s[7],
      header: s[8],
      separator: s[9],
      listFrame: s[10],
      list: s[11],
      item: s[12],
      itemIndicator: s[13],
      label: s[14],
      clear: s[15],
      empty: s[16],
      groupLabel: s[17],
      chips: s[18],
      chip: s[19],
      chipRemove: s[20],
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
    [
      1879,
      2533,
      1897,
      1901,
      2297,
      2725,
      2,
      1,
      314,
      313,
      312,
      1690,
      2084,
      1490,
      2513,
      964,
      934,
      2453,
      2641,
      1482,
      2653,
      1883,
      1887,
      1821,
      1255,
      1259,
      1258,
      1256,
      1464,
      1379,
      780,
      310,
      311,
    ],
    [1879, 2549, 1897, 1902, 1702, 2163, 2448, 1479, 2666, 1474],
    [
      2179,
      1425,
      2549,
      1897,
      1902,
      2714,
      1389,
      344,
      2521,
      2650,
      2279,
      347,
      353,
      362,
    ],
    [
      1425,
      2163,
      1897,
      1491,
      2297,
      340,
      344,
      4,
      381,
      3,
      266,
      384,
      382,
      2157,
      2504,
      942,
      953,
      912,
      2454,
      2463,
      1481,
      2635,
      2648,
      2727,
      1397,
      1400,
      1807,
      355,
      324,
      326,
      383,
    ],
    [
      1425,
      1897,
      943,
      1676,
      2084,
      1491,
      954,
      934,
      2454,
      2463,
      2637,
      2650,
      348,
      344,
      1423,
      1805,
      1806,
    ],
    [2775, 2297],
    [1895, 2796, 2297, 1170, 1171],
    [1702, 1943, 2175, 2302, 2019, 2297, 2512, 916, 2648, 2546, 2495, 2499],
    [1425, 1897, 1901, 2454, 1491, 2466, 2405, 2351],
    [1709, 2549, 941, 919],
    [2145],
    [1946, 2145, 1425, 1429, 2311, 2530],
    [
      1425,
      2775,
      2549,
      993,
      2533,
      1897,
      1901,
      2302,
      2663,
      2297,
      2725,
      2160,
      1492,
      2511,
      2453,
      2481,
      1481,
      2637,
      1478,
      2648,
      2783,
      934,
      1815,
      1261,
      1333,
      1209,
      1211,
      468,
      470,
      456,
      463,
    ],
    [2395, 2179, 1425, 2549, 1897, 1902, 2648, 348, 344, 353, 362],
    [1939, 1481, 2638, 1474, 2650],
    [
      1879,
      1897,
      1902,
      2395,
      2278,
      2297,
      2714,
      1389,
      1359,
      1358,
      1688,
      2163,
      2511,
      2452,
      1481,
      2641,
      1482,
      2653,
      1817,
      1830,
      697,
      1464,
      348,
      353,
      362,
    ],
    [2456, 2471, 2663, 2637, 2650],
    [2468, 2453, 2431, 2324, 2638, 1474, 2650],
    [
      1425,
      1433,
      1897,
      2157,
      1490,
      2504,
      942,
      953,
      912,
      2479,
      2409,
      2358,
      95,
      2727,
      1397,
      1400,
      1807,
    ],
    [
      1879,
      2163,
      2020,
      1897,
      2302,
      257,
      258,
      1705,
      1490,
      2511,
      896,
      2403,
      2347,
      2647,
      1482,
      2648,
    ],
    [
      1879,
      2549,
      1897,
      1902,
      2297,
      2725,
      2521,
      2650,
      1817,
      697,
      1446,
      1447,
      347,
      2583,
    ],
    [2775, 2297, 2163, 1426, 941, 934, 2310, 1481, 2637, 2648, 2360],
    [
      2775,
      2163,
      1426,
      2518,
      941,
      934,
      2310,
      2547,
      2297,
      2494,
      1471,
      1473,
      1460,
      1462,
      1481,
      2635,
      1480,
      2648,
      2360,
    ],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20],
    [0, 1, 2, 3, 4, 21, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20],
    [0, 1, 2, 3, 4, 22, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20],
  ];
}
