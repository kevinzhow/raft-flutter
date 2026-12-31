// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `segmentedControl`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `variant` axis of `segmentedControl`; `css` is the value as written in the raft-ui source.
enum RaftSegmentedControlRecipeVariant {
  default_('default'), onFrame('on-frame');
  const RaftSegmentedControlRecipeVariant(this.css); final String css;
}

/// `iconsOnlyBelow` axis of `segmentedControl`; `css` is the value as written in the raft-ui source.
enum RaftSegmentedControlRecipeIconsOnlyBelow {
  xs('xs'), sm('sm'), md('md'), lg('lg'), xl('xl'), v2xl('2xl');
  const RaftSegmentedControlRecipeIconsOnlyBelow(this.css); final String css;
}

/// Resolved slots of [RaftSegmentedControlRecipe].
class RaftSegmentedControlRecipeStyle {
  const RaftSegmentedControlRecipeStyle({
    required this.root, required this.item, required this.label, required this.count});
  final RaftSlotStyle root, item, label, count;
  Map<String, RaftSlotStyle> get slots => {'root': root, 'item': item, 'label': label, 'count': count};
}

/// raft-ui recipe `segmentedControl` (`dist/components/segmented-control/segmented-control.mjs`, index.mjs:12271).
///
/// Used by: SegmentedControl, SegmentedControlCount, SegmentedControlItem, SegmentedControlLabel.
abstract final class RaftSegmentedControlRecipe {
  static const String recipeName = 'segmentedControl';
  static const List<String> slotNames = ['root', 'item', 'label', 'count'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('variant', ['default', 'on-frame'], null, true),
    RaftRecipeAxis('iconsOnlyBelow', ['xs', 'sm', 'md', 'lg', 'xl', '2xl'], null, true),
    RaftRecipeAxis('inFitToolbar', ['true', 'false'], null, true),
    RaftRecipeAxis('iconsOnlyMeasured', ['true', 'false'], null, true)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftSegmentedControlRecipeStyle resolve({
    RaftSegmentedControlRecipeVariant? variant, RaftSegmentedControlRecipeIconsOnlyBelow? iconsOnlyBelow,
    bool? inFitToolbar, bool? iconsOnlyMeasured, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([variant?.css, iconsOnlyBelow?.css, inFitToolbar?.toString(), iconsOnlyMeasured?.toString()], states, tokens);
    return RaftSegmentedControlRecipeStyle(root: s[0], item: s[1], label: s[2], count: s[3]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    _classPrefix1,
    [2027, 2314, 2748, 2049, 1589, 2464, 1478, 499, 501, 1783, 2054, 2703, 1005, 1027, 997, 2639, 2672, 770, 786, 766, 2223, 1579, 2840, 1580, 2855, 487, 1940, 739, 2726, 1258, 1256, 1264, 1270, 1266, 1267, 1265, 1254, 1255, 1562, 1285, 1292, 1288],
    [2927],
    [1577, 2868, 1578],
    [..._classPrefix1, 1352, 1353, 1351, 1354, 1350],
    _classPrefix2,
    [..._classPrefix2, 1352, 1353, 1351, 1354, 1350],
    _classPrefix3,
    [..._classPrefix3, 1352, 1353, 1351, 1354, 1350],
    _classPrefix4,
    [..._classPrefix4, 1352, 1353, 1351, 1354, 1350],
    _classPrefix5,
    [..._classPrefix5, 1352, 1353, 1351, 1354, 1350],
    _classPrefix6,
    [..._classPrefix6, 1352, 1353, 1351, 1354, 1350],
    _classPrefix7,
    [..._classPrefix7, 1352, 1353, 1351, 1354, 1350],
    _classPrefix8,
    [..._classPrefix8, 1352, 1353, 1351, 1354, 1350],
    _classPrefix9,
    [..._classPrefix9, 1352, 1353, 1351, 1354, 1350],
    _classPrefix10,
    [..._classPrefix10, 1352, 1353, 1351, 1354, 1350],
    _classPrefix11,
    [..._classPrefix11, 1352, 1353, 1351, 1354, 1350],
    _classPrefix12,
    [..._classPrefix12, 1352, 1353, 1351, 1354, 1350],
    _classPrefix13,
    [..._classPrefix13, 1352, 1353, 1351, 1354, 1350],
    _classPrefix14,
    [..._classPrefix14, 1352, 1353, 1351, 1354, 1350],
    _classPrefix15,
    [..._classPrefix15, 1352, 1353, 1351, 1354, 1350],
    _classPrefix16,
    [..._classPrefix16, 1352, 1353, 1351, 1354, 1350],
    _classPrefix17,
    [..._classPrefix17, 1352, 1353, 1351, 1354, 1350],
    _classPrefix18,
    [..._classPrefix18, 1352, 1353, 1351, 1354, 1350],
    _classPrefix19,
    [..._classPrefix19, 1352, 1353, 1351, 1354, 1350],
    _classPrefix20,
    [..._classPrefix20, 1352, 1353, 1351, 1354, 1350],
    _classPrefix21,
    [..._classPrefix21, 1352, 1353, 1351, 1354, 1350],
    _classPrefix22,
    [..._classPrefix22, 1352, 1353, 1351, 1354, 1350],
    _classPrefix23,
    [..._classPrefix23, 1352, 1353, 1351, 1354, 1350],
    _classPrefix24,
    [..._classPrefix24, 1352, 1353, 1351, 1354, 1350],
    _classPrefix25,
    [..._classPrefix25, 1352, 1353, 1351, 1354, 1350],
    _classPrefix26,
    [..._classPrefix26, 1352, 1353, 1351, 1354, 1350],
    _classPrefix27,
    [..._classPrefix27, 1352, 1353, 1351, 1354, 1350],
    _classPrefix28,
    [..._classPrefix28, 1352, 1353, 1351, 1354, 1350],
  ];
  static const List<int> _classPrefix0 = [2027, 2314, 2049, 2976, 2174, 1529, 1596, 2695];
  static const List<int> _classPrefix1 = [..._classPrefix0, 956, 2487, 613, 1376, 1377, 1378, 1379];
  static const List<int> _classPrefix2 = [..._classPrefix1, 2748, 1315, 1316, 1314, 1317, 1313];
  static const List<int> _classPrefix3 = [..._classPrefix1, 259, 260, 258, 261, 257];
  static const List<int> _classPrefix4 = [..._classPrefix3, 2748, 1315, 1316, 1314, 1317, 1313];
  static const List<int> _classPrefix5 = [..._classPrefix1, 249, 250, 248, 251, 247];
  static const List<int> _classPrefix6 = [..._classPrefix5, 2748, 1315, 1316, 1314, 1317, 1313];
  static const List<int> _classPrefix7 = [..._classPrefix1, 244, 245, 243, 246, 242];
  static const List<int> _classPrefix8 = [..._classPrefix7, 2748, 1315, 1316, 1314, 1317, 1313];
  static const List<int> _classPrefix9 = [..._classPrefix1, 238, 239, 237, 240, 236];
  static const List<int> _classPrefix10 = [..._classPrefix9, 2748, 1315, 1316, 1314, 1317, 1313];
  static const List<int> _classPrefix11 = [..._classPrefix1, 254, 255, 253, 256, 252];
  static const List<int> _classPrefix12 = [..._classPrefix11, 2748, 1315, 1316, 1314, 1317, 1313];
  static const List<int> _classPrefix13 = [..._classPrefix1, 222, 223, 221, 224, 220];
  static const List<int> _classPrefix14 = [..._classPrefix13, 2748, 1315, 1316, 1314, 1317, 1313];
  static const List<int> _classPrefix15 = [..._classPrefix0, 2487, 613, 1376, 1377, 1378, 1379, 955, 51, 50, 48, 49, 40, 41, 2726, 44, 43, 47, 45, 46, 42];
  static const List<int> _classPrefix16 = [..._classPrefix15, 2748, 1315, 1316, 1314, 1317, 1313];
  static const List<int> _classPrefix17 = [..._classPrefix15, 259, 260, 258, 261, 257];
  static const List<int> _classPrefix18 = [..._classPrefix17, 2748, 1315, 1316, 1314, 1317, 1313];
  static const List<int> _classPrefix19 = [..._classPrefix15, 249, 250, 248, 251, 247];
  static const List<int> _classPrefix20 = [..._classPrefix19, 2748, 1315, 1316, 1314, 1317, 1313];
  static const List<int> _classPrefix21 = [..._classPrefix15, 244, 245, 243, 246, 242];
  static const List<int> _classPrefix22 = [..._classPrefix21, 2748, 1315, 1316, 1314, 1317, 1313];
  static const List<int> _classPrefix23 = [..._classPrefix15, 238, 239, 237, 240, 236];
  static const List<int> _classPrefix24 = [..._classPrefix23, 2748, 1315, 1316, 1314, 1317, 1313];
  static const List<int> _classPrefix25 = [..._classPrefix15, 254, 255, 253, 256, 252];
  static const List<int> _classPrefix26 = [..._classPrefix25, 2748, 1315, 1316, 1314, 1317, 1313];
  static const List<int> _classPrefix27 = [..._classPrefix15, 222, 223, 221, 224, 220];
  static const List<int> _classPrefix28 = [..._classPrefix27, 2748, 1315, 1316, 1314, 1317, 1313];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3], [4, 1, 2, 3], [0, 1, 2, 3], [5, 1, 2, 3], [6, 1, 2, 3], [5, 1, 2, 3], [0, 1, 2, 3],
    [4, 1, 2, 3], [0, 1, 2, 3], [7, 1, 2, 3], [8, 1, 2, 3], [7, 1, 2, 3], [9, 1, 2, 3], [10, 1, 2, 3],
    [9, 1, 2, 3], [7, 1, 2, 3], [8, 1, 2, 3], [7, 1, 2, 3], [11, 1, 2, 3], [12, 1, 2, 3], [11, 1, 2, 3],
    [13, 1, 2, 3], [14, 1, 2, 3], [13, 1, 2, 3], [11, 1, 2, 3], [12, 1, 2, 3], [11, 1, 2, 3], [15, 1, 2, 3],
    [16, 1, 2, 3], [15, 1, 2, 3], [17, 1, 2, 3], [18, 1, 2, 3], [17, 1, 2, 3], [15, 1, 2, 3], [16, 1, 2, 3],
    [15, 1, 2, 3], [19, 1, 2, 3], [20, 1, 2, 3], [19, 1, 2, 3], [21, 1, 2, 3], [22, 1, 2, 3], [21, 1, 2, 3],
    [19, 1, 2, 3], [20, 1, 2, 3], [19, 1, 2, 3], [23, 1, 2, 3], [24, 1, 2, 3], [23, 1, 2, 3], [25, 1, 2, 3],
    [26, 1, 2, 3], [25, 1, 2, 3], [23, 1, 2, 3], [24, 1, 2, 3], [23, 1, 2, 3], [27, 1, 2, 3], [28, 1, 2, 3],
    [27, 1, 2, 3], [29, 1, 2, 3], [30, 1, 2, 3], [29, 1, 2, 3], [27, 1, 2, 3], [28, 1, 2, 3], [27, 1, 2, 3],
    [0, 1, 2, 3], [4, 1, 2, 3], [0, 1, 2, 3], [5, 1, 2, 3], [6, 1, 2, 3], [5, 1, 2, 3], [0, 1, 2, 3],
    [4, 1, 2, 3], [0, 1, 2, 3], [7, 1, 2, 3], [8, 1, 2, 3], [7, 1, 2, 3], [9, 1, 2, 3], [10, 1, 2, 3],
    [9, 1, 2, 3], [7, 1, 2, 3], [8, 1, 2, 3], [7, 1, 2, 3], [11, 1, 2, 3], [12, 1, 2, 3], [11, 1, 2, 3],
    [13, 1, 2, 3], [14, 1, 2, 3], [13, 1, 2, 3], [11, 1, 2, 3], [12, 1, 2, 3], [11, 1, 2, 3], [15, 1, 2, 3],
    [16, 1, 2, 3], [15, 1, 2, 3], [17, 1, 2, 3], [18, 1, 2, 3], [17, 1, 2, 3], [15, 1, 2, 3], [16, 1, 2, 3],
    [15, 1, 2, 3], [19, 1, 2, 3], [20, 1, 2, 3], [19, 1, 2, 3], [21, 1, 2, 3], [22, 1, 2, 3], [21, 1, 2, 3],
    [19, 1, 2, 3], [20, 1, 2, 3], [19, 1, 2, 3], [23, 1, 2, 3], [24, 1, 2, 3], [23, 1, 2, 3], [25, 1, 2, 3],
    [26, 1, 2, 3], [25, 1, 2, 3], [23, 1, 2, 3], [24, 1, 2, 3], [23, 1, 2, 3], [27, 1, 2, 3], [28, 1, 2, 3],
    [27, 1, 2, 3], [29, 1, 2, 3], [30, 1, 2, 3], [29, 1, 2, 3], [27, 1, 2, 3], [28, 1, 2, 3], [27, 1, 2, 3],
    [31, 1, 2, 3], [32, 1, 2, 3], [31, 1, 2, 3], [33, 1, 2, 3], [34, 1, 2, 3], [33, 1, 2, 3], [31, 1, 2, 3],
    [32, 1, 2, 3], [31, 1, 2, 3], [35, 1, 2, 3], [36, 1, 2, 3], [35, 1, 2, 3], [37, 1, 2, 3], [38, 1, 2, 3],
    [37, 1, 2, 3], [35, 1, 2, 3], [36, 1, 2, 3], [35, 1, 2, 3], [39, 1, 2, 3], [40, 1, 2, 3], [39, 1, 2, 3],
    [41, 1, 2, 3], [42, 1, 2, 3], [41, 1, 2, 3], [39, 1, 2, 3], [40, 1, 2, 3], [39, 1, 2, 3], [43, 1, 2, 3],
    [44, 1, 2, 3], [43, 1, 2, 3], [45, 1, 2, 3], [46, 1, 2, 3], [45, 1, 2, 3], [43, 1, 2, 3], [44, 1, 2, 3],
    [43, 1, 2, 3], [47, 1, 2, 3], [48, 1, 2, 3], [47, 1, 2, 3], [49, 1, 2, 3], [50, 1, 2, 3], [49, 1, 2, 3],
    [47, 1, 2, 3], [48, 1, 2, 3], [47, 1, 2, 3], [51, 1, 2, 3], [52, 1, 2, 3], [51, 1, 2, 3], [53, 1, 2, 3],
    [54, 1, 2, 3], [53, 1, 2, 3], [51, 1, 2, 3], [52, 1, 2, 3], [51, 1, 2, 3], [55, 1, 2, 3], [56, 1, 2, 3],
    [55, 1, 2, 3], [57, 1, 2, 3], [58, 1, 2, 3], [57, 1, 2, 3], [55, 1, 2, 3], [56, 1, 2, 3], [55, 1, 2, 3],
  ];
}
