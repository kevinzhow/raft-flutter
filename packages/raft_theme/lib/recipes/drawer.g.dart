// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `drawer`.
// ignore_for_file: type=lint

import 'recipe_combination_table.dart';
import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `side` axis of `drawer`; `css` is the value as written in the raft-ui source.
enum RaftDrawerRecipeSide {
  down('down'), up('up'), left('left'), right('right');
  const RaftDrawerRecipeSide(this.css); final String css;
}

/// `axis` axis of `drawer`; `css` is the value as written in the raft-ui source.
enum RaftDrawerRecipeAxis {
  x('x'), y('y');
  const RaftDrawerRecipeAxis(this.css); final String css;
}

/// Resolved slots of [RaftDrawerRecipe].
class RaftDrawerRecipeStyle {
  const RaftDrawerRecipeStyle({
    required this.overlay, required this.popup, required this.content, required this.swipeHandle,
    required this.viewport, required this.close, required this.closeButton, required this.closeIcon,
    required this.header, required this.body, required this.bodyFrame, required this.bodyScroll,
    required this.footer, required this.actions, required this.title, required this.description});
  final RaftSlotStyle
    overlay, popup, content, swipeHandle, viewport, close, closeButton, closeIcon, header, body, bodyFrame,
    bodyScroll, footer, actions, title, description;
  Map<String, RaftSlotStyle> get slots => {
    'overlay': overlay, 'popup': popup, 'content': content, 'swipeHandle': swipeHandle, 'viewport': viewport,
    'close': close, 'closeButton': closeButton, 'closeIcon': closeIcon, 'header': header, 'body': body,
    'bodyFrame': bodyFrame, 'bodyScroll': bodyScroll, 'footer': footer, 'actions': actions, 'title': title,
    'description': description};
}

/// raft-ui recipe `drawer` (`dist/components/drawer/drawer.recipe.mjs`, index.mjs:3322).
///
/// Used by: DrawerActions, DrawerBody, DrawerClose, DrawerContent, DrawerDescription, DrawerFooter, DrawerHeader, DrawerOverlay, DrawerTitle.
abstract final class RaftDrawerRecipe {
  static const String recipeName = 'drawer';
  static const List<String> slotNames = [
    'overlay', 'popup', 'content', 'swipeHandle', 'viewport', 'close', 'closeButton', 'closeIcon', 'header',
    'body', 'bodyFrame', 'bodyScroll', 'footer', 'actions', 'title', 'description'
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('side', ['down', 'up', 'left', 'right'], null, true),
    RaftRecipeAxis('axis', ['x', 'y'], null, true),
    RaftRecipeAxis('snapPoints', ['true', 'false'], null, true),
    RaftRecipeAxis('nested', ['false', 'true'], null, true)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftDrawerRecipeStyle resolve({
    RaftDrawerRecipeSide? side, RaftDrawerRecipeAxis? axis, bool? snapPoints, bool? nested,
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([side?.css, axis?.css, snapPoints?.toString(), nested?.toString()], states, tokens);
    return RaftDrawerRecipeStyle(
      overlay: s[0], popup: s[1], content: s[2], swipeHandle: s[3], viewport: s[4], close: s[5],
      closeButton: s[6], closeIcon: s[7], header: s[8], body: s[9], bodyFrame: s[10], bodyScroll: s[11],
      footer: s[12], actions: s[13], title: s[14], description: s[15]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    _classPrefix1,
    _classPrefix5,
    [2921, 1485, 1498, 2338, 1702, 1703, 1522, 2292, 2314, 1523, 1527, 2699, 2728, 1715],
    _classPrefix6,
    [2573, 1521, 2029, 2994, 2726],
    [2748],
    [2750, 2692, 770, 749, 571],
    [2751],
    [1522, 1527, 2052, 1588, 2641, 2618, 2495, 2865],
    _classPrefix7,
    [2292, 1523],
    [1522, 2292, 1523, 1527, 2052, 2631, 2610, 2489, 2865, 643],
    [2355, 2658, 2641, 2617, 2497],
    [1522, 2977, 1527, 2052, 13, 1590],
    [2869, 2850, 2177, 2865, 1579, 2861, 1572],
    [2869, 2177, 2865, 1579, 2840, 2855],
    _classPrefix8,
    [..._classPrefix1, 549],
    [..._classPrefix8, 549],
    [..._classPrefix9, 557, 564, 1530, 2044, 2977, 2160, 547],
    [..._classPrefix6, 2365, 1795, 2943, 922, 865, 926, 888],
    _classPrefix10,
    [1522, 1523, 1527, 643, 2052, 2865, 2292, 2474, 2631, 2610, 2489],
    [2355, 1024, 1018, 2631, 2655],
    [1522, 2977, 2052, 1590, 1530, 1531, 2055, 12],
    [2869, 2850, 1579, 2861, 1572, 2314, 2177, 1523, 2865],
    [2869, 1579, 2840, 2855, 2177, 2865],
    [..._classPrefix5, 558, 565, 1373, 2360, 2199, 2041],
    [..._classPrefix6, 2360, 2944, 902, 864, 1801, 921, 887, 928],
    [..._classPrefix11, 2474],
    [..._classPrefix12, 558, 565, 1373, 2360, 2199, 2041, 540],
    [..._classPrefix11, 2475, 1692],
    _classPrefix14,
    [..._classPrefix6, 923],
    [1522, 1527, 2052, 1588, 2641, 2495, 2865, 2615],
    [..._classPrefix9, 546, 562, 569, 2299, 2097, 2712, 2506, 557, 564, 1530, 2044, 2977, 2160, 547],
    [..._classPrefix10, 2615],
    [..._classPrefix14, 558, 565, 1373, 2360, 2199, 2041],
    [..._classPrefix15, 546, 562, 569, 1028, 2299, 2097, 2712, 547, 2506, 558, 565, 1373, 2360, 2199, 2041, 540],
    _classPrefix16,
    _classPrefix18,
    [..._classPrefix9, 545, 563, 568, 2096, 2700, 2625, 557, 564, 1530, 2044, 2977, 2160, 547],
    [..._classPrefix18, 2365, 1795, 2943, 922, 865, 926, 888],
    [..._classPrefix16, 558, 565, 1373, 2360, 2199, 2041],
    [..._classPrefix18, 2360, 2944, 902, 864, 1801, 921, 887, 928],
    [..._classPrefix15, 545, 563, 568, 2892, 2096, 2700, 547, 2625, 558, 565, 1373, 2360, 2199, 2041, 540],
    [..._classPrefix19, 2073],
    _classPrefix20,
    [..._classPrefix9, 543, 561, 566, 2073, 557, 564, 1530, 2044, 2977, 2160, 547],
    [..._classPrefix20, 2365, 1795, 2943, 922, 865, 926, 888],
    [..._classPrefix19, 558, 565, 1373, 2360, 2199, 2041],
    [..._classPrefix20, 2360, 2944, 902, 864, 1801, 921, 887, 928],
    [..._classPrefix12, 543, 561, 566, 558, 565, 1373, 2360, 2199, 2041, 540],
    [..._classPrefix21, 2675],
    _classPrefix22,
    [..._classPrefix9, 544, 560, 567, 2675, 557, 564, 1530, 2044, 2977, 2160, 547],
    [..._classPrefix22, 2365, 1795, 2943, 922, 865, 926, 888],
    [..._classPrefix21, 558, 565, 1373, 2360, 2199, 2041],
    [..._classPrefix12, 544, 560, 567, 558, 565, 1373, 2360, 2199, 2041, 540],
  ];
  static const List<int> _classPrefix0 = [2445, 2921, 1486, 1498, 1438, 1305, 1304, 1299, 2338, 1521, 2029, 2994, 2307, 2726, 2800];
  static const List<int> _classPrefix1 = [..._classPrefix0, 970];
  static const List<int> _classPrefix2 = [539, 542, 534, 551, 559, 552, 550, 553, 554, 556, 555, 2455, 2908, 2440, 1002, 2915, 1488, 1493, 2985, 1301, 1440, 1438, 1436, 1307, 1304, 1294, 1446, 1375, 2338, 1742, 2572, 1521, 2994, 1522, 1777];
  static const List<int> _classPrefix3 = [..._classPrefix2, 1527, 2464];
  static const List<int> _classPrefix4 = [..._classPrefix3, 548];
  static const List<int> _classPrefix5 = [..._classPrefix4, 541, 1374, 977, 2850, 2743, 2684, 2688];
  static const List<int> _classPrefix6 = [2921, 1485, 2338, 1702, 1703, 2672, 2992, 2748, 1060, 2726, 741, 866, 884, 916, 871];
  static const List<int> _classPrefix7 = [1522, 1523, 1527, 2052, 2641, 2615, 2497, 2865, 643];
  static const List<int> _classPrefix8 = [..._classPrefix0, 971];
  static const List<int> _classPrefix9 = [..._classPrefix2, 2464, 541, 1374, 977, 2850, 2743, 2684, 2688];
  static const List<int> _classPrefix10 = [1522, 2290, 2748, 1530, 2049, 2053, 1590, 2648, 2865, 1006, 1018, 2629, 293, 296];
  static const List<int> _classPrefix11 = [..._classPrefix7, 2292];
  static const List<int> _classPrefix12 = [..._classPrefix4, 1374, 977, 2850, 2743, 2684, 2688];
  static const List<int> _classPrefix13 = [..._classPrefix3, 541, 1374, 977, 2850, 2743, 2684, 2688];
  static const List<int> _classPrefix14 = [..._classPrefix13, 546, 562, 569, 1028, 2299, 2097, 2712, 547, 2506];
  static const List<int> _classPrefix15 = [..._classPrefix3, 1374, 977, 2850, 2743, 2684, 2688];
  static const List<int> _classPrefix16 = [..._classPrefix13, 545, 563, 568, 2892, 2096, 2700, 547, 2625];
  static const List<int> _classPrefix17 = [..._classPrefix6, 2454];
  static const List<int> _classPrefix18 = [..._classPrefix17, 883];
  static const List<int> _classPrefix19 = [..._classPrefix5, 543, 561, 566];
  static const List<int> _classPrefix20 = [..._classPrefix17, 911];
  static const List<int> _classPrefix21 = [..._classPrefix5, 544, 560, 567];
  static const List<int> _classPrefix22 = [..._classPrefix6, 903];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const _combos = RaftRecipeCombinationTable(135, [
    RaftRecipeCombinationColumn([(stride: 3, options: 3), (stride: 1, options: 3)], [0, 0, 16, 17, 17, 18, 0, 0, 16]),
    RaftRecipeCombinationColumn([(stride: 27, options: 5), (stride: 9, options: 3), (stride: 3, options: 3)], [1, 1, 1, 19, 19, 19, 27, 30, 27, 32, 32, 32, 35, 35, 35, 37, 38, 37, 39, 39, 39, 41, 41, 41, 43, 45, 43, 46, 46, 46, 48, 48, 48, 50, 52, 50, 53, 53, 53, 55, 55, 55, 57, 58, 57]),
    RaftRecipeCombinationColumn([], [2]),
    RaftRecipeCombinationColumn([(stride: 27, options: 5), (stride: 9, options: 3)], [3, 20, 28, 33, 20, 28, 40, 42, 44, 47, 49, 51, 54, 56, 28]),
    RaftRecipeCombinationColumn([], [4]),
    RaftRecipeCombinationColumn([], [5]),
    RaftRecipeCombinationColumn([], [6]),
    RaftRecipeCombinationColumn([], [7]),
    RaftRecipeCombinationColumn([(stride: 27, options: 5), (stride: 9, options: 3)], [8, 21, 8, 34, 36, 34, 8, 21, 8, 8, 21, 8, 8, 21, 8]),
    RaftRecipeCombinationColumn([(stride: 9, options: 3), (stride: 3, options: 3)], [9, 9, 9, 22, 22, 22, 29, 31, 29]),
    RaftRecipeCombinationColumn([], [10]),
    RaftRecipeCombinationColumn([], [11]),
    RaftRecipeCombinationColumn([(stride: 9, options: 3)], [12, 23, 12]),
    RaftRecipeCombinationColumn([(stride: 9, options: 3)], [13, 24, 13]),
    RaftRecipeCombinationColumn([(stride: 9, options: 3)], [14, 25, 14]),
    RaftRecipeCombinationColumn([(stride: 9, options: 3)], [15, 26, 15]),
  ]);
}
