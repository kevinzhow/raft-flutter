// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `segmentedControl`.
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
    [2023, 2310, 2741, 2045, 1585, 2460, 1474, 497, 499, 1779, 2050, 2696, 1001, 1023, 993, 2632, 2665, 766, 782, 762, 2219, 1575, 2833, 1576, 2848, 485, 1936, 735, 2719, 1254, 1252, 1260, 1266, 1262, 1263, 1261, 1250, 1251, 1558, 1281, 1288, 1284],
    [2920],
    [1573, 2861, 1574],
    [..._classPrefix1, 1348, 1349, 1347, 1350, 1346],
    _classPrefix2,
    [..._classPrefix2, 1348, 1349, 1347, 1350, 1346],
    _classPrefix3,
    [..._classPrefix3, 1348, 1349, 1347, 1350, 1346],
    _classPrefix4,
    [..._classPrefix4, 1348, 1349, 1347, 1350, 1346],
    _classPrefix5,
    [..._classPrefix5, 1348, 1349, 1347, 1350, 1346],
    _classPrefix6,
    [..._classPrefix6, 1348, 1349, 1347, 1350, 1346],
    _classPrefix7,
    [..._classPrefix7, 1348, 1349, 1347, 1350, 1346],
    _classPrefix8,
    [..._classPrefix8, 1348, 1349, 1347, 1350, 1346],
    _classPrefix9,
    [..._classPrefix9, 1348, 1349, 1347, 1350, 1346],
    _classPrefix10,
    [..._classPrefix10, 1348, 1349, 1347, 1350, 1346],
    _classPrefix11,
    [..._classPrefix11, 1348, 1349, 1347, 1350, 1346],
    _classPrefix12,
    [..._classPrefix12, 1348, 1349, 1347, 1350, 1346],
    _classPrefix13,
    [..._classPrefix13, 1348, 1349, 1347, 1350, 1346],
    _classPrefix14,
    [..._classPrefix14, 1348, 1349, 1347, 1350, 1346],
    _classPrefix15,
    [..._classPrefix15, 1348, 1349, 1347, 1350, 1346],
    _classPrefix16,
    [..._classPrefix16, 1348, 1349, 1347, 1350, 1346],
    _classPrefix17,
    [..._classPrefix17, 1348, 1349, 1347, 1350, 1346],
    _classPrefix18,
    [..._classPrefix18, 1348, 1349, 1347, 1350, 1346],
    _classPrefix19,
    [..._classPrefix19, 1348, 1349, 1347, 1350, 1346],
    _classPrefix20,
    [..._classPrefix20, 1348, 1349, 1347, 1350, 1346],
    _classPrefix21,
    [..._classPrefix21, 1348, 1349, 1347, 1350, 1346],
    _classPrefix22,
    [..._classPrefix22, 1348, 1349, 1347, 1350, 1346],
    _classPrefix23,
    [..._classPrefix23, 1348, 1349, 1347, 1350, 1346],
    _classPrefix24,
    [..._classPrefix24, 1348, 1349, 1347, 1350, 1346],
    _classPrefix25,
    [..._classPrefix25, 1348, 1349, 1347, 1350, 1346],
    _classPrefix26,
    [..._classPrefix26, 1348, 1349, 1347, 1350, 1346],
    _classPrefix27,
    [..._classPrefix27, 1348, 1349, 1347, 1350, 1346],
    _classPrefix28,
    [..._classPrefix28, 1348, 1349, 1347, 1350, 1346],
  ];
  static const List<int> _classPrefix0 = [2023, 2310, 2045, 2969, 2170, 1525, 1592, 2688];
  static const List<int> _classPrefix1 = [..._classPrefix0, 952, 2483, 611, 1372, 1373, 1374, 1375];
  static const List<int> _classPrefix2 = [..._classPrefix1, 2741, 1311, 1312, 1310, 1313, 1309];
  static const List<int> _classPrefix3 = [..._classPrefix1, 258, 259, 257, 260, 256];
  static const List<int> _classPrefix4 = [..._classPrefix3, 2741, 1311, 1312, 1310, 1313, 1309];
  static const List<int> _classPrefix5 = [..._classPrefix1, 248, 249, 247, 250, 246];
  static const List<int> _classPrefix6 = [..._classPrefix5, 2741, 1311, 1312, 1310, 1313, 1309];
  static const List<int> _classPrefix7 = [..._classPrefix1, 243, 244, 242, 245, 241];
  static const List<int> _classPrefix8 = [..._classPrefix7, 2741, 1311, 1312, 1310, 1313, 1309];
  static const List<int> _classPrefix9 = [..._classPrefix1, 237, 238, 236, 239, 235];
  static const List<int> _classPrefix10 = [..._classPrefix9, 2741, 1311, 1312, 1310, 1313, 1309];
  static const List<int> _classPrefix11 = [..._classPrefix1, 253, 254, 252, 255, 251];
  static const List<int> _classPrefix12 = [..._classPrefix11, 2741, 1311, 1312, 1310, 1313, 1309];
  static const List<int> _classPrefix13 = [..._classPrefix1, 221, 222, 220, 223, 219];
  static const List<int> _classPrefix14 = [..._classPrefix13, 2741, 1311, 1312, 1310, 1313, 1309];
  static const List<int> _classPrefix15 = [..._classPrefix0, 2483, 611, 1372, 1373, 1374, 1375, 951, 51, 50, 48, 49, 40, 41, 2719, 44, 43, 47, 45, 46, 42];
  static const List<int> _classPrefix16 = [..._classPrefix15, 2741, 1311, 1312, 1310, 1313, 1309];
  static const List<int> _classPrefix17 = [..._classPrefix15, 258, 259, 257, 260, 256];
  static const List<int> _classPrefix18 = [..._classPrefix17, 2741, 1311, 1312, 1310, 1313, 1309];
  static const List<int> _classPrefix19 = [..._classPrefix15, 248, 249, 247, 250, 246];
  static const List<int> _classPrefix20 = [..._classPrefix19, 2741, 1311, 1312, 1310, 1313, 1309];
  static const List<int> _classPrefix21 = [..._classPrefix15, 243, 244, 242, 245, 241];
  static const List<int> _classPrefix22 = [..._classPrefix21, 2741, 1311, 1312, 1310, 1313, 1309];
  static const List<int> _classPrefix23 = [..._classPrefix15, 237, 238, 236, 239, 235];
  static const List<int> _classPrefix24 = [..._classPrefix23, 2741, 1311, 1312, 1310, 1313, 1309];
  static const List<int> _classPrefix25 = [..._classPrefix15, 253, 254, 252, 255, 251];
  static const List<int> _classPrefix26 = [..._classPrefix25, 2741, 1311, 1312, 1310, 1313, 1309];
  static const List<int> _classPrefix27 = [..._classPrefix15, 221, 222, 220, 223, 219];
  static const List<int> _classPrefix28 = [..._classPrefix27, 2741, 1311, 1312, 1310, 1313, 1309];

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
