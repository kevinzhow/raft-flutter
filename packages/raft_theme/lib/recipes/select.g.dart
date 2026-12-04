// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `select`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `chrome` axis of `select` (default `default`).
enum RaftSelectRecipeChrome {
  default_('default'),
  field('field');

  const RaftSelectRecipeChrome(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftSelectRecipe].
class RaftSelectRecipeStyle {
  const RaftSelectRecipeStyle({
    required this.trigger,
    required this.icon,
    required this.value,
    required this.fitFrame,
    required this.sizer,
    required this.sizerLabel,
    required this.sizerPlaceholder,
    required this.positioner,
    required this.content,
    required this.listFrame,
    required this.list,
    required this.item,
    required this.actionItem,
    required this.itemLeading,
    required this.itemIndicator,
    required this.itemText,
    required this.itemDescription,
    required this.label,
    required this.group,
    required this.groupLabel,
    required this.separator,
    required this.scrollArrow,
    required this.empty,
  });

  /// Slot `trigger`.
  final RaftSlotStyle trigger;

  /// Slot `icon`.
  final RaftSlotStyle icon;

  /// Slot `value`.
  final RaftSlotStyle value;

  /// Slot `fitFrame`.
  final RaftSlotStyle fitFrame;

  /// Slot `sizer`.
  final RaftSlotStyle sizer;

  /// Slot `sizerLabel`.
  final RaftSlotStyle sizerLabel;

  /// Slot `sizerPlaceholder`.
  final RaftSlotStyle sizerPlaceholder;

  /// Slot `positioner`.
  final RaftSlotStyle positioner;

  /// Slot `content`.
  final RaftSlotStyle content;

  /// Slot `listFrame`.
  final RaftSlotStyle listFrame;

  /// Slot `list`.
  final RaftSlotStyle list;

  /// Slot `item`.
  final RaftSlotStyle item;

  /// Slot `actionItem`.
  final RaftSlotStyle actionItem;

  /// Slot `itemLeading`.
  final RaftSlotStyle itemLeading;

  /// Slot `itemIndicator`.
  final RaftSlotStyle itemIndicator;

  /// Slot `itemText`.
  final RaftSlotStyle itemText;

  /// Slot `itemDescription`.
  final RaftSlotStyle itemDescription;

  /// Slot `label`.
  final RaftSlotStyle label;

  /// Slot `group`.
  final RaftSlotStyle group;

  /// Slot `groupLabel`.
  final RaftSlotStyle groupLabel;

  /// Slot `separator`.
  final RaftSlotStyle separator;

  /// Slot `scrollArrow`.
  final RaftSlotStyle scrollArrow;

  /// Slot `empty`.
  final RaftSlotStyle empty;

  Map<String, RaftSlotStyle> get slots => {
    'trigger': trigger,
    'icon': icon,
    'value': value,
    'fitFrame': fitFrame,
    'sizer': sizer,
    'sizerLabel': sizerLabel,
    'sizerPlaceholder': sizerPlaceholder,
    'positioner': positioner,
    'content': content,
    'listFrame': listFrame,
    'list': list,
    'item': item,
    'actionItem': actionItem,
    'itemLeading': itemLeading,
    'itemIndicator': itemIndicator,
    'itemText': itemText,
    'itemDescription': itemDescription,
    'label': label,
    'group': group,
    'groupLabel': groupLabel,
    'separator': separator,
    'scrollArrow': scrollArrow,
    'empty': empty,
  };
}

/// raft-ui recipe `select` (`dist/components/select/select.mjs`, index.mjs:10059).
///
/// Used by: SelectActionItem, SelectContent, SelectGroup, SelectGroupLabel, SelectIcon, SelectItem, SelectItemDescription, SelectItemIndicator, SelectItemLeading, SelectItemText, SelectLabel, SelectList, SelectPopup, SelectScrollDownArrow, SelectScrollUpArrow, SelectSeparator, SelectTrigger, SelectValue.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftSelectRecipe {
  static const String recipeName = 'select';
  static const List<String> slotNames = [
    'trigger',
    'icon',
    'value',
    'fitFrame',
    'sizer',
    'sizerLabel',
    'sizerPlaceholder',
    'positioner',
    'content',
    'listFrame',
    'list',
    'item',
    'actionItem',
    'itemLeading',
    'itemIndicator',
    'itemText',
    'itemDescription',
    'label',
    'group',
    'groupLabel',
    'separator',
    'scrollArrow',
    'empty',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('chrome', ['default', 'field'], 'default', false),
    RaftRecipeAxis('fit', ['true', 'false'], null, true),
  ];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftSelectRecipeStyle resolve({
    RaftSelectRecipeChrome? chrome,
    bool? fit,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots(
      [chrome?.css, fit?.toString()],
      states,
      tokens,
    );
    return RaftSelectRecipeStyle(
      trigger: s[0],
      icon: s[1],
      value: s[2],
      fitFrame: s[3],
      sizer: s[4],
      sizerLabel: s[5],
      sizerPlaceholder: s[6],
      positioner: s[7],
      content: s[8],
      listFrame: s[9],
      list: s[10],
      item: s[11],
      actionItem: s[12],
      itemLeading: s[13],
      itemIndicator: s[14],
      itemText: s[15],
      itemDescription: s[16],
      label: s[17],
      group: s[18],
      groupLabel: s[19],
      separator: s[20],
      scrollArrow: s[21],
      empty: s[22],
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
      ..._classPrefix1,
      2797,
      1508,
      2531,
      2434,
      2375,
      953,
      964,
      1844,
      2704,
      1499,
      2679,
      1311,
      1312,
      1220,
      1394,
      1210,
      1381,
      1291,
      1295,
      1292,
      1293,
      388,
      389,
    ],
    [2205, 1442, 2579, 1926, 1931, 2751, 349, 2681, 2304, 354, 358, 367],
    [949, 2188, 1443, 2754, 2694],
    [1532, 2188, 1443, 1537],
    [999, 2553, 1442, 1696, 1446, 2327, 2418, 1923, 2563],
    [2801, 1499],
    [2801, 1495],
    [1924, 2818, 2322, 1182, 1183],
    [
      1980,
      2511,
      1442,
      2202,
      1446,
      2327,
      2045,
      2322,
      2539,
      927,
      2336,
      2679,
      2576,
      2522,
      2526,
    ],
    [176, 2166],
    [1969, 2166, 2561, 1442, 1446, 2475],
    [
      ..._classPrefix2,
      2669,
      1495,
      2679,
      945,
      1839,
      1276,
      1349,
      1346,
      1223,
      1225,
      345,
      349,
      361,
      328,
      331,
    ],
    [
      ..._classPrefix3,
      2669,
      1495,
      2684,
      945,
      1839,
      1276,
      1223,
      1225,
      345,
      349,
      328,
      331,
    ],
    [1442, 2579, 1926, 1931, 471, 473, 2598, 2684, 345, 349, 328, 331],
    [2418, 2205, 1442, 2579, 1926, 1931, 2679, 354, 349, 358, 367],
    [2188, 1443, 1956, 2805],
    [2312, 2188, 817, 2805, 654, 1498, 2670, 1497, 2681],
    [1962, 1498, 2678, 1499, 2684],
    [1442, 1446],
    [2493, 2478, 2456, 2350, 2670, 1491, 2681],
    [1732, 2579, 952, 176, 2230, 930],
    [
      697,
      1919,
      2819,
      1442,
      1710,
      2797,
      1004,
      1926,
      1931,
      2322,
      1020,
      1019,
      471,
      473,
      927,
      2681,
    ],
    [2478, 2493, 2694, 2669, 2681],
    [
      ..._classPrefix1,
      1508,
      2531,
      2434,
      2375,
      953,
      964,
      1844,
      2704,
      1499,
      2679,
      1311,
      1312,
      1220,
      1394,
      1210,
      1381,
      1291,
      1295,
      1292,
      1293,
      388,
      389,
      2794,
      2194,
      2025,
    ],
    [
      ..._classPrefix0,
      2797,
      1508,
      953,
      964,
      1844,
      2679,
      1312,
      1220,
      1394,
      1210,
      1381,
      1291,
      1295,
      1292,
      1293,
      388,
      389,
      2479,
      2677,
      1493,
      0,
      8,
      1725,
      2531,
      2488,
      1310,
    ],
    [2801, 1493],
    [
      ..._classPrefix2,
      2679,
      945,
      1839,
      1276,
      1349,
      1346,
      1223,
      1225,
      345,
      349,
      361,
      328,
      331,
      2677,
      1493,
      7,
    ],
    [
      ..._classPrefix3,
      2684,
      945,
      1839,
      1276,
      1223,
      1225,
      345,
      349,
      328,
      331,
      2677,
      1493,
    ],
    [
      ..._classPrefix0,
      1508,
      953,
      964,
      1844,
      2679,
      1312,
      1220,
      1394,
      1210,
      1381,
      1291,
      1295,
      1292,
      1293,
      388,
      389,
      2479,
      2677,
      1493,
      0,
      8,
      1725,
      2531,
      2488,
      1310,
      2794,
      2194,
      2025,
    ],
  ];
  static const List<int> _classPrefix0 = [
    1908,
    2563,
    1926,
    1930,
    2322,
    1294,
    2,
    1,
    321,
    320,
    390,
  ];
  static const List<int> _classPrefix1 = [..._classPrefix0, 1725];
  static const List<int> _classPrefix2 = [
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
    1450,
    1523,
    1528,
    2538,
    2478,
    2508,
  ];
  static const List<int> _classPrefix3 = [
    1442,
    2797,
    2579,
    1004,
    2563,
    1926,
    1509,
    2327,
    2694,
    2322,
    2185,
    2538,
    2478,
    2508,
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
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
      16,
      17,
      18,
      19,
      20,
      21,
      22,
    ],
    [
      23,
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
      16,
      17,
      18,
      19,
      20,
      21,
      22,
    ],
    [
      24,
      1,
      2,
      3,
      4,
      25,
      25,
      7,
      8,
      9,
      10,
      26,
      27,
      13,
      14,
      15,
      16,
      17,
      18,
      19,
      20,
      21,
      22,
    ],
    [
      28,
      1,
      2,
      3,
      4,
      25,
      25,
      7,
      8,
      9,
      10,
      26,
      27,
      13,
      14,
      15,
      16,
      17,
      18,
      19,
      20,
      21,
      22,
    ],
    [
      24,
      1,
      2,
      3,
      4,
      25,
      25,
      7,
      8,
      9,
      10,
      26,
      27,
      13,
      14,
      15,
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
