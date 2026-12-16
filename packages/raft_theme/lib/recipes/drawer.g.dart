// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `drawer`.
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
    [2914, 1481, 1494, 2334, 1698, 1699, 1518, 2288, 2310, 1519, 1523, 2692, 2721, 1711],
    _classPrefix6,
    [2569, 1517, 2025, 2987, 2719],
    [2741],
    [2743, 2685, 766, 745, 569],
    [2744],
    [1518, 1523, 2048, 1584, 2634, 2611, 2491, 2858],
    _classPrefix7,
    [2288, 1519],
    [1518, 2288, 1519, 1523, 2048, 2624, 2603, 2485, 2858, 641],
    [2351, 2651, 2634, 2610, 2493],
    [1518, 2970, 1523, 2048, 13, 1586],
    [2862, 2843, 2173, 2858, 1575, 2854, 1568],
    [2862, 2173, 2858, 1575, 2833, 2848],
    _classPrefix8,
    [..._classPrefix1, 547],
    [..._classPrefix8, 547],
    [..._classPrefix9, 555, 562, 1526, 2040, 2970, 2156, 545],
    [..._classPrefix6, 2361, 1791, 2936, 918, 861, 922, 884],
    _classPrefix10,
    [1518, 1519, 1523, 641, 2048, 2858, 2288, 2470, 2624, 2603, 2485],
    [2351, 1020, 1014, 2624, 2648],
    [1518, 2970, 2048, 1586, 1526, 1527, 2051, 12],
    [2862, 2843, 1575, 2854, 1568, 2310, 2173, 1519, 2858],
    [2862, 1575, 2833, 2848, 2173, 2858],
    [..._classPrefix5, 556, 563, 1369, 2356, 2195, 2037],
    [..._classPrefix6, 2356, 2937, 898, 860, 1797, 917, 883, 924],
    [..._classPrefix11, 2470],
    [..._classPrefix12, 556, 563, 1369, 2356, 2195, 2037, 538],
    [..._classPrefix11, 2471, 1688],
    _classPrefix14,
    [..._classPrefix6, 919],
    [1518, 1523, 2048, 1584, 2634, 2491, 2858, 2608],
    [..._classPrefix9, 544, 560, 567, 2295, 2093, 2705, 2502, 555, 562, 1526, 2040, 2970, 2156, 545],
    [..._classPrefix10, 2608],
    [..._classPrefix14, 556, 563, 1369, 2356, 2195, 2037],
    [..._classPrefix15, 544, 560, 567, 1024, 2295, 2093, 2705, 545, 2502, 556, 563, 1369, 2356, 2195, 2037, 538],
    _classPrefix16,
    _classPrefix18,
    [..._classPrefix9, 543, 561, 566, 2092, 2693, 2618, 555, 562, 1526, 2040, 2970, 2156, 545],
    [..._classPrefix18, 2361, 1791, 2936, 918, 861, 922, 884],
    [..._classPrefix16, 556, 563, 1369, 2356, 2195, 2037],
    [..._classPrefix18, 2356, 2937, 898, 860, 1797, 917, 883, 924],
    [..._classPrefix15, 543, 561, 566, 2885, 2092, 2693, 545, 2618, 556, 563, 1369, 2356, 2195, 2037, 538],
    [..._classPrefix19, 2069],
    _classPrefix20,
    [..._classPrefix9, 541, 559, 564, 2069, 555, 562, 1526, 2040, 2970, 2156, 545],
    [..._classPrefix20, 2361, 1791, 2936, 918, 861, 922, 884],
    [..._classPrefix19, 556, 563, 1369, 2356, 2195, 2037],
    [..._classPrefix20, 2356, 2937, 898, 860, 1797, 917, 883, 924],
    [..._classPrefix12, 541, 559, 564, 556, 563, 1369, 2356, 2195, 2037, 538],
    [..._classPrefix21, 2668],
    _classPrefix22,
    [..._classPrefix9, 542, 558, 565, 2668, 555, 562, 1526, 2040, 2970, 2156, 545],
    [..._classPrefix22, 2361, 1791, 2936, 918, 861, 922, 884],
    [..._classPrefix21, 556, 563, 1369, 2356, 2195, 2037],
    [..._classPrefix12, 542, 558, 565, 556, 563, 1369, 2356, 2195, 2037, 538],
  ];
  static const List<int> _classPrefix0 = [2441, 2914, 1482, 1494, 1434, 1301, 1300, 1295, 2334, 1517, 2025, 2987, 2303, 2719, 2793];
  static const List<int> _classPrefix1 = [..._classPrefix0, 966];
  static const List<int> _classPrefix2 = [537, 540, 532, 549, 557, 550, 548, 551, 552, 554, 553, 2451, 2901, 2436, 998, 2908, 1484, 1489, 2978, 1297, 1436, 1434, 1432, 1303, 1300, 1290, 1442, 1371, 2334, 1738, 2568, 1517, 2987, 1518, 1773];
  static const List<int> _classPrefix3 = [..._classPrefix2, 1523, 2460];
  static const List<int> _classPrefix4 = [..._classPrefix3, 546];
  static const List<int> _classPrefix5 = [..._classPrefix4, 539, 1370, 973, 2843, 2736, 2677, 2681];
  static const List<int> _classPrefix6 = [2914, 1481, 2334, 1698, 1699, 2665, 2985, 2741, 1056, 2719, 737, 862, 880, 912, 867];
  static const List<int> _classPrefix7 = [1518, 1519, 1523, 2048, 2634, 2608, 2493, 2858, 641];
  static const List<int> _classPrefix8 = [..._classPrefix0, 967];
  static const List<int> _classPrefix9 = [..._classPrefix2, 2460, 539, 1370, 973, 2843, 2736, 2677, 2681];
  static const List<int> _classPrefix10 = [1518, 2286, 2741, 1526, 2045, 2049, 1586, 2641, 2858, 1002, 1014, 2622, 292, 295];
  static const List<int> _classPrefix11 = [..._classPrefix7, 2288];
  static const List<int> _classPrefix12 = [..._classPrefix4, 1370, 973, 2843, 2736, 2677, 2681];
  static const List<int> _classPrefix13 = [..._classPrefix3, 539, 1370, 973, 2843, 2736, 2677, 2681];
  static const List<int> _classPrefix14 = [..._classPrefix13, 544, 560, 567, 1024, 2295, 2093, 2705, 545, 2502];
  static const List<int> _classPrefix15 = [..._classPrefix3, 1370, 973, 2843, 2736, 2677, 2681];
  static const List<int> _classPrefix16 = [..._classPrefix13, 543, 561, 566, 2885, 2092, 2693, 545, 2618];
  static const List<int> _classPrefix17 = [..._classPrefix6, 2450];
  static const List<int> _classPrefix18 = [..._classPrefix17, 879];
  static const List<int> _classPrefix19 = [..._classPrefix5, 541, 559, 564];
  static const List<int> _classPrefix20 = [..._classPrefix17, 907];
  static const List<int> _classPrefix21 = [..._classPrefix5, 542, 558, 565];
  static const List<int> _classPrefix22 = [..._classPrefix6, 899];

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
