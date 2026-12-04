// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `segmentedControl`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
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

/// raft-ui recipe `segmentedControl` (`dist/components/segmented-control/segmented-control.mjs`, index.mjs:12005).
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

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftSegmentedControlRecipeStyle resolve({
    RaftSegmentedControlRecipeVariant? variant,
    RaftSegmentedControlRecipeIconsOnlyBelow? iconsOnlyBelow,
    bool? inFitToolbar,
    bool? iconsOnlyMeasured,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots(
      [
        variant?.css,
        iconsOnlyBelow?.css,
        inFitToolbar?.toString(),
        iconsOnlyMeasured?.toString(),
      ],
      states,
      tokens,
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
  }) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    _classPrefix1,
    [
      1908,
      2188,
      2579,
      1926,
      1507,
      2322,
      1400,
      471,
      473,
      1690,
      1931,
      2540,
      953,
      975,
      945,
      2479,
      2511,
      729,
      745,
      726,
      2094,
      1498,
      2669,
      1499,
      2684,
      459,
      1841,
      702,
      1192,
      1190,
      1198,
      1204,
      1200,
      1201,
      1199,
      1188,
      1189,
      1481,
      1219,
      1225,
      1221,
    ],
    [2754],
    [1496, 2697, 1497],
    [..._classPrefix1, 1279, 1280, 1278, 1281, 1277],
    _classPrefix2,
    [..._classPrefix2, 1279, 1280, 1278, 1281, 1277],
    _classPrefix3,
    [..._classPrefix3, 1279, 1280, 1278, 1281, 1277],
    _classPrefix4,
    [..._classPrefix4, 1279, 1280, 1278, 1281, 1277],
    _classPrefix5,
    [..._classPrefix5, 1279, 1280, 1278, 1281, 1277],
    _classPrefix6,
    [..._classPrefix6, 1279, 1280, 1278, 1281, 1277],
    _classPrefix7,
    [..._classPrefix7, 1279, 1280, 1278, 1281, 1277],
    _classPrefix8,
    [..._classPrefix8, 1279, 1280, 1278, 1281, 1277],
    _classPrefix9,
    [..._classPrefix9, 1279, 1280, 1278, 1281, 1277],
    _classPrefix10,
    [..._classPrefix10, 1279, 1280, 1278, 1281, 1277],
    _classPrefix11,
    [..._classPrefix11, 1279, 1280, 1278, 1281, 1277],
    _classPrefix12,
    [..._classPrefix12, 1279, 1280, 1278, 1281, 1277],
    _classPrefix13,
    [..._classPrefix13, 1279, 1280, 1278, 1281, 1277],
    _classPrefix14,
    [..._classPrefix14, 1279, 1280, 1278, 1281, 1277],
    _classPrefix15,
    [..._classPrefix15, 1279, 1280, 1278, 1281, 1277],
    _classPrefix16,
    [..._classPrefix16, 1279, 1280, 1278, 1281, 1277],
    _classPrefix17,
    [..._classPrefix17, 1279, 1280, 1278, 1281, 1277],
    _classPrefix18,
    [..._classPrefix18, 1279, 1280, 1278, 1281, 1277],
    _classPrefix19,
    [..._classPrefix19, 1279, 1280, 1278, 1281, 1277],
    _classPrefix20,
    [..._classPrefix20, 1279, 1280, 1278, 1281, 1277],
    _classPrefix21,
    [..._classPrefix21, 1279, 1280, 1278, 1281, 1277],
    _classPrefix22,
    [..._classPrefix22, 1279, 1280, 1278, 1281, 1277],
    _classPrefix23,
    [..._classPrefix23, 1279, 1280, 1278, 1281, 1277],
    _classPrefix24,
    [..._classPrefix24, 1279, 1280, 1278, 1281, 1277],
    _classPrefix25,
    [..._classPrefix25, 1279, 1280, 1278, 1281, 1277],
    _classPrefix26,
    [..._classPrefix26, 1279, 1280, 1278, 1281, 1277],
    _classPrefix27,
    [..._classPrefix27, 1279, 1280, 1278, 1281, 1277],
    _classPrefix28,
    [..._classPrefix28, 1279, 1280, 1278, 1281, 1277],
  ];
  static const List<int> _classPrefix0 = [
    1908,
    2188,
    1926,
    2796,
    2046,
    1448,
    1514,
    2532,
  ];
  static const List<int> _classPrefix1 = [
    ..._classPrefix0,
    907,
    2343,
    579,
    1303,
    1304,
    1305,
    1306,
  ];
  static const List<int> _classPrefix2 = [
    ..._classPrefix1,
    2579,
    1248,
    1249,
    1247,
    1250,
    1246,
  ];
  static const List<int> _classPrefix3 = [
    ..._classPrefix1,
    234,
    235,
    233,
    236,
    232,
  ];
  static const List<int> _classPrefix4 = [
    ..._classPrefix3,
    2579,
    1248,
    1249,
    1247,
    1250,
    1246,
  ];
  static const List<int> _classPrefix5 = [
    ..._classPrefix1,
    224,
    225,
    223,
    226,
    222,
  ];
  static const List<int> _classPrefix6 = [
    ..._classPrefix5,
    2579,
    1248,
    1249,
    1247,
    1250,
    1246,
  ];
  static const List<int> _classPrefix7 = [
    ..._classPrefix1,
    219,
    220,
    218,
    221,
    217,
  ];
  static const List<int> _classPrefix8 = [
    ..._classPrefix7,
    2579,
    1248,
    1249,
    1247,
    1250,
    1246,
  ];
  static const List<int> _classPrefix9 = [
    ..._classPrefix1,
    213,
    214,
    212,
    215,
    211,
  ];
  static const List<int> _classPrefix10 = [
    ..._classPrefix9,
    2579,
    1248,
    1249,
    1247,
    1250,
    1246,
  ];
  static const List<int> _classPrefix11 = [
    ..._classPrefix1,
    229,
    230,
    228,
    231,
    227,
  ];
  static const List<int> _classPrefix12 = [
    ..._classPrefix11,
    2579,
    1248,
    1249,
    1247,
    1250,
    1246,
  ];
  static const List<int> _classPrefix13 = [
    ..._classPrefix1,
    203,
    204,
    202,
    205,
    201,
  ];
  static const List<int> _classPrefix14 = [
    ..._classPrefix13,
    2579,
    1248,
    1249,
    1247,
    1250,
    1246,
  ];
  static const List<int> _classPrefix15 = [
    ..._classPrefix0,
    2343,
    579,
    1303,
    1304,
    1305,
    1306,
    906,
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
    2579,
    1248,
    1249,
    1247,
    1250,
    1246,
  ];
  static const List<int> _classPrefix17 = [
    ..._classPrefix15,
    234,
    235,
    233,
    236,
    232,
  ];
  static const List<int> _classPrefix18 = [
    ..._classPrefix17,
    2579,
    1248,
    1249,
    1247,
    1250,
    1246,
  ];
  static const List<int> _classPrefix19 = [
    ..._classPrefix15,
    224,
    225,
    223,
    226,
    222,
  ];
  static const List<int> _classPrefix20 = [
    ..._classPrefix19,
    2579,
    1248,
    1249,
    1247,
    1250,
    1246,
  ];
  static const List<int> _classPrefix21 = [
    ..._classPrefix15,
    219,
    220,
    218,
    221,
    217,
  ];
  static const List<int> _classPrefix22 = [
    ..._classPrefix21,
    2579,
    1248,
    1249,
    1247,
    1250,
    1246,
  ];
  static const List<int> _classPrefix23 = [
    ..._classPrefix15,
    213,
    214,
    212,
    215,
    211,
  ];
  static const List<int> _classPrefix24 = [
    ..._classPrefix23,
    2579,
    1248,
    1249,
    1247,
    1250,
    1246,
  ];
  static const List<int> _classPrefix25 = [
    ..._classPrefix15,
    229,
    230,
    228,
    231,
    227,
  ];
  static const List<int> _classPrefix26 = [
    ..._classPrefix25,
    2579,
    1248,
    1249,
    1247,
    1250,
    1246,
  ];
  static const List<int> _classPrefix27 = [
    ..._classPrefix15,
    203,
    204,
    202,
    205,
    201,
  ];
  static const List<int> _classPrefix28 = [
    ..._classPrefix27,
    2579,
    1248,
    1249,
    1247,
    1250,
    1246,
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
