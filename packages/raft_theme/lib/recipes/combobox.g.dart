// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `combobox`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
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

/// raft-ui recipe `combobox` (`dist/components/combobox/combobox.mjs`, index.mjs:9564).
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

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftComboboxRecipeStyle resolve({
    RaftComboboxRecipeInputOwner? inputOwner,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([inputOwner?.css], states, tokens);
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
  }) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [
      1908,
      2563,
      1926,
      1930,
      2322,
      2,
      1,
      319,
      318,
      317,
      1728,
      1507,
      2540,
      975,
      945,
      2478,
      2673,
      1499,
      2684,
      1912,
      1916,
      1845,
      1270,
      1274,
      1273,
      1271,
      1481,
      1395,
      785,
      315,
      316,
    ],
    [1908, 2579, 1926, 1931, 1724, 2188, 2473, 1496, 2697, 1491],
    [2205, 1442, 2579, 1926, 1931, 349, 2548, 2681, 2304, 353, 358, 367],
    [
      1442,
      2188,
      1926,
      1508,
      2322,
      345,
      349,
      5,
      3,
      4,
      274,
      6,
      386,
      2179,
      2531,
      953,
      964,
      923,
      2479,
      2488,
      1498,
      2667,
      2679,
      2750,
      1411,
      1416,
      1831,
      360,
      329,
      331,
      387,
    ],
    [
      1442,
      1926,
      954,
      1699,
      2107,
      1508,
      965,
      945,
      2479,
      2488,
      2669,
      2681,
      354,
      349,
      1440,
      1829,
      1830,
    ],
    [2797, 2322],
    [1924, 2818, 2322, 1182, 1183],
    [
      1980,
      1442,
      1724,
      2201,
      1446,
      2327,
      2045,
      2322,
      2539,
      927,
      2679,
      2576,
      2522,
      2526,
    ],
    [1442, 1926, 1930, 2479, 1508, 2491, 2430, 2376],
    [1732, 2579, 952, 930],
    [2166],
    [1969, 2166, 1442, 1446, 2336, 2560],
    [
      1442,
      2797,
      2579,
      1004,
      2563,
      1926,
      1930,
      2327,
      2694,
      2322,
      2185,
      1509,
      2538,
      2478,
      2508,
      1498,
      2669,
      1495,
      2679,
      2805,
      945,
      1839,
      1276,
      1349,
      1223,
      1225,
      471,
      473,
      459,
      466,
    ],
    [2418, 2205, 1442, 2579, 1926, 1931, 2679, 354, 349, 358, 367],
    [1962, 1498, 2670, 1491, 2681],
    [
      1908,
      1926,
      1931,
      2418,
      2303,
      2322,
      1375,
      1374,
      1711,
      2188,
      2538,
      2477,
      1498,
      2673,
      1499,
      2684,
      1841,
      1854,
      702,
      1481,
      354,
      358,
      367,
    ],
    [2481, 2496, 2694, 2669, 2681],
    [2493, 2478, 2456, 2350, 2670, 1491, 2681],
    [
      1442,
      1450,
      1926,
      2179,
      1507,
      2531,
      953,
      964,
      923,
      2504,
      2434,
      2383,
      95,
      2750,
      1411,
      1416,
      1831,
    ],
    [
      1908,
      2188,
      2046,
      1926,
      2327,
      265,
      266,
      1727,
      1507,
      2538,
      907,
      2428,
      2372,
      2678,
      1499,
      2679,
    ],
    [
      1908,
      2579,
      1926,
      1931,
      2322,
      2548,
      2681,
      1841,
      702,
      1463,
      1464,
      353,
      2614,
    ],
    [2797, 2322, 2188, 1443, 952, 945, 2335, 1498, 2669, 2679, 2385],
    [
      2797,
      2188,
      1443,
      2545,
      952,
      945,
      2335,
      2577,
      2322,
      2521,
      1488,
      1490,
      1477,
      1479,
      1498,
      2667,
      1497,
      2679,
      2385,
    ],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20],
    [0, 1, 2, 3, 4, 21, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20],
    [0, 1, 2, 3, 4, 22, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20],
  ];
}
