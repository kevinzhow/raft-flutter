// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `segmentedControl`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `variant` axis of `segmentedControl`.
enum RaftSegmentedControlRecipeVariant {
  default_('default'),
  onFrame('on-frame');

  const RaftSegmentedControlRecipeVariant(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// `iconsOnlyBelow` axis of `segmentedControl`.
enum RaftSegmentedControlRecipeIconsOnlyBelow {
  xs('xs'),
  sm('sm'),
  md('md'),
  lg('lg'),
  xl('xl'),
  v2xl('2xl');

  const RaftSegmentedControlRecipeIconsOnlyBelow(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftSegmentedControlRecipe].
class RaftSegmentedControlRecipeStyle {
  const RaftSegmentedControlRecipeStyle({
    required this.root,
    required this.item,
    required this.label,
    required this.count,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `item`.
  final RaftSlotStyle item;

  /// Slot `label`.
  final RaftSlotStyle label;

  /// Slot `count`.
  final RaftSlotStyle count;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'item': item,
    'label': label,
    'count': count,
  };
}

/// raft-ui recipe `segmentedControl` (`dist/components/segmented-control/segmented-control.mjs`, index.mjs:11217).
///
/// Used by: SegmentedControl, SegmentedControlCount, SegmentedControlItem, SegmentedControlLabel.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftSegmentedControlRecipe {
  static const String recipeName = 'segmentedControl';
  static const List<String> slotNames = ['root', 'item', 'label', 'count'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('variant', ['default', 'on-frame'], null, true),
    RaftRecipeAxis(
      'iconsOnlyBelow',
      ['xs', 'sm', 'md', 'lg', 'xl', '2xl'],
      null,
      true,
    ),
    RaftRecipeAxis('inFitToolbar', ['true', 'false'], null, true),
    RaftRecipeAxis('iconsOnlyMeasured', ['true', 'false'], null, true),
  ];

  static RaftSegmentedControlRecipeStyle resolve({
    RaftSegmentedControlRecipeVariant? variant,
    RaftSegmentedControlRecipeIconsOnlyBelow? iconsOnlyBelow,
    bool? inFitToolbar,
    bool? iconsOnlyMeasured,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [
        variant?.css,
        iconsOnlyBelow?.css,
        inFitToolbar?.toString(),
        iconsOnlyMeasured?.toString(),
      ],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return RaftSegmentedControlRecipeStyle(
      root: s[0],
      item: s[1],
      label: s[2],
      count: s[3],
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
    _classPrefix1,
    [
      1879,
      2163,
      2549,
      1897,
      1490,
      2297,
      1384,
      468,
      470,
      1667,
      1902,
      2513,
      942,
      964,
      934,
      2454,
      2484,
      723,
      738,
      720,
      2071,
      1481,
      2637,
      1482,
      2653,
      456,
      1817,
      697,
      1180,
      1178,
      1184,
      1190,
      1186,
      1187,
      1185,
      1176,
      1177,
      1464,
      1205,
      1211,
      1207,
    ],
    [2731],
    [1479, 2666, 1480],
    [..._classPrefix1, 1264, 1265, 1263, 1266, 1262],
    _classPrefix2,
    [..._classPrefix2, 1264, 1265, 1263, 1266, 1262],
    _classPrefix3,
    [..._classPrefix3, 1264, 1265, 1263, 1266, 1262],
    _classPrefix4,
    [..._classPrefix4, 1264, 1265, 1263, 1266, 1262],
    _classPrefix5,
    [..._classPrefix5, 1264, 1265, 1263, 1266, 1262],
    _classPrefix6,
    [..._classPrefix6, 1264, 1265, 1263, 1266, 1262],
    _classPrefix7,
    [..._classPrefix7, 1264, 1265, 1263, 1266, 1262],
    _classPrefix8,
    [..._classPrefix8, 1264, 1265, 1263, 1266, 1262],
    _classPrefix9,
    [..._classPrefix9, 1264, 1265, 1263, 1266, 1262],
    _classPrefix10,
    [..._classPrefix10, 1264, 1265, 1263, 1266, 1262],
    _classPrefix11,
    [..._classPrefix11, 1264, 1265, 1263, 1266, 1262],
    _classPrefix12,
    [..._classPrefix12, 1264, 1265, 1263, 1266, 1262],
    _classPrefix13,
    [..._classPrefix13, 1264, 1265, 1263, 1266, 1262],
    _classPrefix14,
    [..._classPrefix14, 1264, 1265, 1263, 1266, 1262],
    _classPrefix15,
    [..._classPrefix15, 1264, 1265, 1263, 1266, 1262],
    _classPrefix16,
    [..._classPrefix16, 1264, 1265, 1263, 1266, 1262],
    _classPrefix17,
    [..._classPrefix17, 1264, 1265, 1263, 1266, 1262],
    _classPrefix18,
    [..._classPrefix18, 1264, 1265, 1263, 1266, 1262],
    _classPrefix19,
    [..._classPrefix19, 1264, 1265, 1263, 1266, 1262],
    _classPrefix20,
    [..._classPrefix20, 1264, 1265, 1263, 1266, 1262],
    _classPrefix21,
    [..._classPrefix21, 1264, 1265, 1263, 1266, 1262],
    _classPrefix22,
    [..._classPrefix22, 1264, 1265, 1263, 1266, 1262],
    _classPrefix23,
    [..._classPrefix23, 1264, 1265, 1263, 1266, 1262],
    _classPrefix24,
    [..._classPrefix24, 1264, 1265, 1263, 1266, 1262],
    _classPrefix25,
    [..._classPrefix25, 1264, 1265, 1263, 1266, 1262],
    _classPrefix26,
    [..._classPrefix26, 1264, 1265, 1263, 1266, 1262],
    _classPrefix27,
    [..._classPrefix27, 1264, 1265, 1263, 1266, 1262],
    _classPrefix28,
    [..._classPrefix28, 1264, 1265, 1263, 1266, 1262],
  ];
  static const List<int> _classPrefix0 = [
    1879,
    2163,
    1897,
    2774,
    2020,
    1431,
    1497,
    2505,
  ];
  static const List<int> _classPrefix1 = [
    ..._classPrefix0,
    896,
    2318,
    574,
    2064,
    1288,
    1289,
    1290,
    1291,
  ];
  static const List<int> _classPrefix2 = [
    ..._classPrefix1,
    2549,
    1233,
    1234,
    1232,
    1235,
    1231,
  ];
  static const List<int> _classPrefix3 = [
    ..._classPrefix1,
    227,
    228,
    226,
    229,
    225,
  ];
  static const List<int> _classPrefix4 = [
    ..._classPrefix3,
    2549,
    1233,
    1234,
    1232,
    1235,
    1231,
  ];
  static const List<int> _classPrefix5 = [
    ..._classPrefix1,
    217,
    218,
    216,
    219,
    215,
  ];
  static const List<int> _classPrefix6 = [
    ..._classPrefix5,
    2549,
    1233,
    1234,
    1232,
    1235,
    1231,
  ];
  static const List<int> _classPrefix7 = [
    ..._classPrefix1,
    212,
    213,
    211,
    214,
    210,
  ];
  static const List<int> _classPrefix8 = [
    ..._classPrefix7,
    2549,
    1233,
    1234,
    1232,
    1235,
    1231,
  ];
  static const List<int> _classPrefix9 = [
    ..._classPrefix1,
    206,
    207,
    205,
    208,
    204,
  ];
  static const List<int> _classPrefix10 = [
    ..._classPrefix9,
    2549,
    1233,
    1234,
    1232,
    1235,
    1231,
  ];
  static const List<int> _classPrefix11 = [
    ..._classPrefix1,
    222,
    223,
    221,
    224,
    220,
  ];
  static const List<int> _classPrefix12 = [
    ..._classPrefix11,
    2549,
    1233,
    1234,
    1232,
    1235,
    1231,
  ];
  static const List<int> _classPrefix13 = [
    ..._classPrefix1,
    196,
    197,
    195,
    198,
    194,
  ];
  static const List<int> _classPrefix14 = [
    ..._classPrefix13,
    2549,
    1233,
    1234,
    1232,
    1235,
    1231,
  ];
  static const List<int> _classPrefix15 = [
    ..._classPrefix0,
    2318,
    574,
    2064,
    1288,
    1289,
    1290,
    1291,
    895,
    49,
    48,
    46,
    47,
    38,
    39,
    42,
    41,
    45,
    43,
    44,
    40,
  ];
  static const List<int> _classPrefix16 = [
    ..._classPrefix15,
    2549,
    1233,
    1234,
    1232,
    1235,
    1231,
  ];
  static const List<int> _classPrefix17 = [
    ..._classPrefix15,
    227,
    228,
    226,
    229,
    225,
  ];
  static const List<int> _classPrefix18 = [
    ..._classPrefix17,
    2549,
    1233,
    1234,
    1232,
    1235,
    1231,
  ];
  static const List<int> _classPrefix19 = [
    ..._classPrefix15,
    217,
    218,
    216,
    219,
    215,
  ];
  static const List<int> _classPrefix20 = [
    ..._classPrefix19,
    2549,
    1233,
    1234,
    1232,
    1235,
    1231,
  ];
  static const List<int> _classPrefix21 = [
    ..._classPrefix15,
    212,
    213,
    211,
    214,
    210,
  ];
  static const List<int> _classPrefix22 = [
    ..._classPrefix21,
    2549,
    1233,
    1234,
    1232,
    1235,
    1231,
  ];
  static const List<int> _classPrefix23 = [
    ..._classPrefix15,
    206,
    207,
    205,
    208,
    204,
  ];
  static const List<int> _classPrefix24 = [
    ..._classPrefix23,
    2549,
    1233,
    1234,
    1232,
    1235,
    1231,
  ];
  static const List<int> _classPrefix25 = [
    ..._classPrefix15,
    222,
    223,
    221,
    224,
    220,
  ];
  static const List<int> _classPrefix26 = [
    ..._classPrefix25,
    2549,
    1233,
    1234,
    1232,
    1235,
    1231,
  ];
  static const List<int> _classPrefix27 = [
    ..._classPrefix15,
    196,
    197,
    195,
    198,
    194,
  ];
  static const List<int> _classPrefix28 = [
    ..._classPrefix27,
    2549,
    1233,
    1234,
    1232,
    1235,
    1231,
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3],
    [4, 1, 2, 3],
    [0, 1, 2, 3],
    [5, 1, 2, 3],
    [6, 1, 2, 3],
    [5, 1, 2, 3],
    [0, 1, 2, 3],
    [4, 1, 2, 3],
    [0, 1, 2, 3],
    [7, 1, 2, 3],
    [8, 1, 2, 3],
    [7, 1, 2, 3],
    [9, 1, 2, 3],
    [10, 1, 2, 3],
    [9, 1, 2, 3],
    [7, 1, 2, 3],
    [8, 1, 2, 3],
    [7, 1, 2, 3],
    [11, 1, 2, 3],
    [12, 1, 2, 3],
    [11, 1, 2, 3],
    [13, 1, 2, 3],
    [14, 1, 2, 3],
    [13, 1, 2, 3],
    [11, 1, 2, 3],
    [12, 1, 2, 3],
    [11, 1, 2, 3],
    [15, 1, 2, 3],
    [16, 1, 2, 3],
    [15, 1, 2, 3],
    [17, 1, 2, 3],
    [18, 1, 2, 3],
    [17, 1, 2, 3],
    [15, 1, 2, 3],
    [16, 1, 2, 3],
    [15, 1, 2, 3],
    [19, 1, 2, 3],
    [20, 1, 2, 3],
    [19, 1, 2, 3],
    [21, 1, 2, 3],
    [22, 1, 2, 3],
    [21, 1, 2, 3],
    [19, 1, 2, 3],
    [20, 1, 2, 3],
    [19, 1, 2, 3],
    [23, 1, 2, 3],
    [24, 1, 2, 3],
    [23, 1, 2, 3],
    [25, 1, 2, 3],
    [26, 1, 2, 3],
    [25, 1, 2, 3],
    [23, 1, 2, 3],
    [24, 1, 2, 3],
    [23, 1, 2, 3],
    [27, 1, 2, 3],
    [28, 1, 2, 3],
    [27, 1, 2, 3],
    [29, 1, 2, 3],
    [30, 1, 2, 3],
    [29, 1, 2, 3],
    [27, 1, 2, 3],
    [28, 1, 2, 3],
    [27, 1, 2, 3],
    [0, 1, 2, 3],
    [4, 1, 2, 3],
    [0, 1, 2, 3],
    [5, 1, 2, 3],
    [6, 1, 2, 3],
    [5, 1, 2, 3],
    [0, 1, 2, 3],
    [4, 1, 2, 3],
    [0, 1, 2, 3],
    [7, 1, 2, 3],
    [8, 1, 2, 3],
    [7, 1, 2, 3],
    [9, 1, 2, 3],
    [10, 1, 2, 3],
    [9, 1, 2, 3],
    [7, 1, 2, 3],
    [8, 1, 2, 3],
    [7, 1, 2, 3],
    [11, 1, 2, 3],
    [12, 1, 2, 3],
    [11, 1, 2, 3],
    [13, 1, 2, 3],
    [14, 1, 2, 3],
    [13, 1, 2, 3],
    [11, 1, 2, 3],
    [12, 1, 2, 3],
    [11, 1, 2, 3],
    [15, 1, 2, 3],
    [16, 1, 2, 3],
    [15, 1, 2, 3],
    [17, 1, 2, 3],
    [18, 1, 2, 3],
    [17, 1, 2, 3],
    [15, 1, 2, 3],
    [16, 1, 2, 3],
    [15, 1, 2, 3],
    [19, 1, 2, 3],
    [20, 1, 2, 3],
    [19, 1, 2, 3],
    [21, 1, 2, 3],
    [22, 1, 2, 3],
    [21, 1, 2, 3],
    [19, 1, 2, 3],
    [20, 1, 2, 3],
    [19, 1, 2, 3],
    [23, 1, 2, 3],
    [24, 1, 2, 3],
    [23, 1, 2, 3],
    [25, 1, 2, 3],
    [26, 1, 2, 3],
    [25, 1, 2, 3],
    [23, 1, 2, 3],
    [24, 1, 2, 3],
    [23, 1, 2, 3],
    [27, 1, 2, 3],
    [28, 1, 2, 3],
    [27, 1, 2, 3],
    [29, 1, 2, 3],
    [30, 1, 2, 3],
    [29, 1, 2, 3],
    [27, 1, 2, 3],
    [28, 1, 2, 3],
    [27, 1, 2, 3],
    [31, 1, 2, 3],
    [32, 1, 2, 3],
    [31, 1, 2, 3],
    [33, 1, 2, 3],
    [34, 1, 2, 3],
    [33, 1, 2, 3],
    [31, 1, 2, 3],
    [32, 1, 2, 3],
    [31, 1, 2, 3],
    [35, 1, 2, 3],
    [36, 1, 2, 3],
    [35, 1, 2, 3],
    [37, 1, 2, 3],
    [38, 1, 2, 3],
    [37, 1, 2, 3],
    [35, 1, 2, 3],
    [36, 1, 2, 3],
    [35, 1, 2, 3],
    [39, 1, 2, 3],
    [40, 1, 2, 3],
    [39, 1, 2, 3],
    [41, 1, 2, 3],
    [42, 1, 2, 3],
    [41, 1, 2, 3],
    [39, 1, 2, 3],
    [40, 1, 2, 3],
    [39, 1, 2, 3],
    [43, 1, 2, 3],
    [44, 1, 2, 3],
    [43, 1, 2, 3],
    [45, 1, 2, 3],
    [46, 1, 2, 3],
    [45, 1, 2, 3],
    [43, 1, 2, 3],
    [44, 1, 2, 3],
    [43, 1, 2, 3],
    [47, 1, 2, 3],
    [48, 1, 2, 3],
    [47, 1, 2, 3],
    [49, 1, 2, 3],
    [50, 1, 2, 3],
    [49, 1, 2, 3],
    [47, 1, 2, 3],
    [48, 1, 2, 3],
    [47, 1, 2, 3],
    [51, 1, 2, 3],
    [52, 1, 2, 3],
    [51, 1, 2, 3],
    [53, 1, 2, 3],
    [54, 1, 2, 3],
    [53, 1, 2, 3],
    [51, 1, 2, 3],
    [52, 1, 2, 3],
    [51, 1, 2, 3],
    [55, 1, 2, 3],
    [56, 1, 2, 3],
    [55, 1, 2, 3],
    [57, 1, 2, 3],
    [58, 1, 2, 3],
    [57, 1, 2, 3],
    [55, 1, 2, 3],
    [56, 1, 2, 3],
    [55, 1, 2, 3],
  ];
}
