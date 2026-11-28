// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `select`.
// ignore_for_file: type=lint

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

/// raft-ui recipe `select` (`dist/components/select/select.mjs`, index.mjs:9274).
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

  static RaftSelectRecipeStyle resolve({
    RaftSelectRecipeChrome? chrome,
    bool? fit,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [chrome?.css, fit?.toString()],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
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
      1279,
      2,
      1,
      316,
      315,
      387,
      1703,
      2775,
      1491,
      2504,
      2409,
      2350,
      942,
      953,
      1820,
      2672,
      1482,
      2648,
      1295,
      1296,
      1206,
      1378,
      1196,
      1365,
      1276,
      1280,
      1277,
      1278,
      385,
      386,
    ],
    [2179, 1425, 2549, 1897, 1902, 2728, 344, 2650, 2279, 348, 353, 362],
    [938, 2163, 1426, 2731, 2663],
    [1514, 2163, 1426, 1519],
    [988, 2526, 1425, 1673, 1429, 2302, 2395, 1894, 2533],
    [2779, 1482],
    [2779, 1478],
    [1895, 2796, 2297, 1170, 1171],
    [
      2484,
      1943,
      2176,
      2302,
      2019,
      2297,
      2512,
      916,
      2311,
      2648,
      2546,
      2495,
      2499,
    ],
    [170, 2145],
    [1946, 2145, 2531, 1425, 1429, 2450],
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
      1433,
      1505,
      1510,
      2511,
      2453,
      2481,
      2637,
      1478,
      2648,
      934,
      1815,
      1261,
      1333,
      1330,
      1209,
      1211,
      340,
      344,
      356,
      323,
      326,
    ],
    [
      1425,
      2775,
      2549,
      993,
      2533,
      1897,
      1492,
      2302,
      2663,
      2297,
      2725,
      2160,
      2511,
      2453,
      2481,
      2637,
      1478,
      2653,
      934,
      1815,
      1261,
      1209,
      1211,
      340,
      344,
      323,
      326,
    ],
    [1425, 2549, 1897, 1902, 468, 470, 2567, 2653, 340, 344, 323, 326],
    [2395, 2179, 1425, 2549, 1897, 1902, 2648, 348, 344, 353, 362],
    [2163, 1426, 1933, 2783],
    [2287, 2163, 806, 2783, 648, 1481, 2638, 1480, 2650],
    [1939, 1481, 2647, 1482, 2653],
    [1425, 1429],
    [2468, 2453, 2431, 2324, 2638, 1474, 2650],
    [1709, 2549, 941, 170, 2204, 919],
    [
      691,
      1890,
      2797,
      1425,
      1687,
      2775,
      993,
      1897,
      1902,
      2297,
      2725,
      1008,
      1007,
      468,
      470,
      916,
      2650,
    ],
    [2453, 2468, 2663, 2637, 2650],
    [
      1879,
      2533,
      1897,
      1901,
      2297,
      2725,
      1279,
      2,
      1,
      316,
      315,
      387,
      1703,
      1491,
      2504,
      2409,
      2350,
      942,
      953,
      1820,
      2672,
      1482,
      2648,
      1295,
      1296,
      1206,
      1378,
      1196,
      1365,
      1276,
      1280,
      1277,
      1278,
      385,
      386,
      2773,
      2169,
      2001,
    ],
    [
      1879,
      2533,
      1897,
      1901,
      2297,
      2725,
      1279,
      2,
      1,
      316,
      315,
      387,
      2775,
      1491,
      942,
      953,
      1820,
      2648,
      1296,
      1206,
      1378,
      1196,
      1365,
      1276,
      1280,
      1277,
      1278,
      385,
      386,
      2454,
      2646,
      1476,
      0,
      6,
      1703,
      2504,
      2463,
      1294,
    ],
    [2779, 1476],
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
      1433,
      1505,
      1510,
      2511,
      2453,
      2481,
      2648,
      934,
      1815,
      1261,
      1333,
      1330,
      1209,
      1211,
      340,
      344,
      356,
      323,
      326,
      2646,
      1476,
      5,
    ],
    [
      1425,
      2775,
      2549,
      993,
      2533,
      1897,
      1492,
      2302,
      2663,
      2297,
      2725,
      2160,
      2511,
      2453,
      2481,
      2653,
      934,
      1815,
      1261,
      1209,
      1211,
      340,
      344,
      323,
      326,
      2646,
      1476,
    ],
    [
      1879,
      2533,
      1897,
      1901,
      2297,
      2725,
      1279,
      2,
      1,
      316,
      315,
      387,
      1491,
      942,
      953,
      1820,
      2648,
      1296,
      1206,
      1378,
      1196,
      1365,
      1276,
      1280,
      1277,
      1278,
      385,
      386,
      2454,
      2646,
      1476,
      0,
      6,
      1703,
      2504,
      2463,
      1294,
      2773,
      2169,
      2001,
    ],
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
