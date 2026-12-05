// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `buttonVariants`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `variant` axis of `buttonVariants` (default `default`); `css` is the value as written in the raft-ui source.
enum RaftButtonRecipeVariant {
    primary('primary'), accent('accent'), warning('warning'), danger('danger'), default_('default'),
    outline('outline'), information('information'), muted('muted'), success('success'),
    dangerSecondary('danger-secondary'), dangerOutline('danger-outline'), ghost('ghost'), onFrame('on-frame');
  const RaftButtonRecipeVariant(this.css); final String css;
}

/// `size` axis of `buttonVariants` (default `md`); `css` is the value as written in the raft-ui source.
enum RaftButtonRecipeSize {
    xs('xs'), sm('sm'), md('md'), lg('lg'), xl('xl'), iconXs('icon-xs'), iconSm('icon-sm'), iconMd('icon-md'),
    iconLg('icon-lg');
  const RaftButtonRecipeSize(this.css); final String css;
}

/// Resolved slots of [RaftButtonRecipe].
class RaftButtonRecipeStyle {
  const RaftButtonRecipeStyle({required this.root, required this.content, required this.loadingIndicator});
  final RaftSlotStyle root, content, loadingIndicator;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'content': content, 'loadingIndicator': loadingIndicator};
}

/// raft-ui recipe `buttonVariants` (`dist/components/button/button.mjs`, index.mjs:770).
///
/// Used by: Button, MessageListJumpPill, MessageListJumpPillDismiss.
abstract final class RaftButtonRecipe {
  static const String recipeName = 'buttonVariants';
  static const List<String> slotNames = ['root', 'content', 'loadingIndicator'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('variant', ['primary', 'accent', 'warning', 'danger', 'default', 'outline', 'information', 'muted', 'success', 'danger-secondary', 'danger-outline', 'ghost', 'on-frame'], 'default', false),
    RaftRecipeAxis('size', ['xs', 'sm', 'md', 'lg', 'xl', 'icon-xs', 'icon-sm', 'icon-md', 'icon-lg'], 'md', false)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftButtonRecipeStyle resolve({
    RaftButtonRecipeVariant? variant, RaftButtonRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([variant?.css, size?.css], states, tokens);
    return RaftButtonRecipeStyle(root: s[0], content: s[1], loadingIndicator: s[2]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [..._classPrefix3, 1728, 1508, 2540, 2479, 2488, 2673, 1783, 1781, 459, 381, 729, 745, 726, 2093],
    [2511, 2819, 1908, 2188, 2046, 1926, 1931, 1516, 1054],
    [2418, 697, 1910, 2819, 1442, 1926, 1931],
    [..._classPrefix3, 1725, 1508, 2531, 2481, 2488, 2704, 1784, 1782, 463, 382, 729, 745, 727],
    [..._classPrefix3, 1726, 1508, 2540, 2482, 2488, 2667, 463, 382],
    [..._classPrefix3, 2619, 2540, 2335, 463, 729, 712, 2091],
    [..._classPrefix3, 2621, 2538, 2335, 459, 729, 711],
    [..._classPrefix3, 2618, 2531, 2335, 465, 729, 713],
    [..._classPrefix4, 1728, 1508, 2540, 2479, 2488, 2673, 1783, 1781, 459, 381, 729, 745, 726, 2093],
    [..._classPrefix4, 1725, 1508, 2531, 2481, 2488, 2704, 1784, 1782, 463, 382, 729, 745, 727],
    [..._classPrefix4, 1726, 1508, 2540, 2482, 2488, 2667, 463, 382],
    [..._classPrefix4, 2619, 2540, 2335, 463, 729, 712, 2091],
    [..._classPrefix4, 2621, 2538, 2335, 459, 729, 711],
    [..._classPrefix4, 2618, 2531, 2335, 465, 729, 713],
    [..._classPrefix5, 1728, 1508, 2540, 2479, 2488, 2673, 1783, 1781, 459, 381, 729, 745, 726, 2093],
    [..._classPrefix5, 1725, 1508, 2531, 2481, 2488, 2704, 1784, 1782, 463, 382, 729, 745, 727],
    [..._classPrefix5, 1726, 1508, 2540, 2482, 2488, 2667, 463, 382],
    [..._classPrefix5, 2619, 2540, 2335, 463, 729, 712, 2091],
    [..._classPrefix5, 2621, 2538, 2335, 459, 729, 711],
    [..._classPrefix5, 2618, 2531, 2335, 465, 729, 713],
    [..._classPrefix7, 1728, 1508, 2540, 2479, 2488, 2673, 1783, 1781, 459, 381, 729, 745, 726, 2093],
    [..._classPrefix7, 1725, 1508, 2531, 2481, 2488, 2704, 1784, 1782, 463, 382, 729, 745, 727],
    [..._classPrefix7, 1726, 1508, 2540, 2482, 2488, 2667, 463, 382],
    [..._classPrefix7, 2619, 2540, 2335, 463, 729, 712, 2091],
    [..._classPrefix7, 2621, 2538, 2335, 459, 729, 711],
    [..._classPrefix7, 2618, 2531, 2335, 465, 729, 713],
    [..._classPrefix8, 1728, 1508, 2540, 2479, 2488, 2673, 1783, 1781, 459, 381, 729, 745, 726, 2093],
    [..._classPrefix8, 1725, 1508, 2531, 2481, 2488, 2704, 1784, 1782, 463, 382, 729, 745, 727],
    [..._classPrefix8, 1726, 1508, 2540, 2482, 2488, 2667, 463, 382],
    [..._classPrefix8, 2619, 2540, 2335, 463, 729, 712, 2091],
    [..._classPrefix8, 2621, 2538, 2335, 459, 729, 711],
    [..._classPrefix8, 2618, 2531, 2335, 465, 729, 713],
    [..._classPrefix9, 1728, 1508, 2540, 2479, 2488, 2673, 1783, 1781, 459, 381, 729, 745, 726, 2093, 1902, 1901, 1903, 1899, 1904, 1900],
    [..._classPrefix9, 1725, 1508, 2531, 2481, 2488, 2704, 1784, 1782, 463, 382, 729, 745, 727, 1902, 1901, 1903, 1899, 1904, 1900],
    [..._classPrefix9, 1726, 1508, 2540, 2482, 2488, 2667, 463, 382, 1902, 1901, 1903, 1899, 1904, 1900],
    [..._classPrefix11, 2619, 2540, 2335, 463, 729, 712, 2091, 1391, 1389, 790, 788, 545],
    [..._classPrefix11, 2621, 2538, 2335, 459, 729, 711, 1391, 1389, 790, 788, 547],
    [..._classPrefix11, 2618, 2531, 2335, 465, 729, 713, 1391, 1389, 790, 788, 544],
    [..._classPrefix12, 1508, 2540, 2488, 1783, 1781, 459, 381, 729, 745, 2093, 1685, 2478, 2704, 724],
    [..._classPrefix12, 1725, 1508, 2531, 2481, 2488, 2704, 1784, 1782, 463, 382, 729, 745, 727],
    [..._classPrefix12, 1726, 1508, 2540, 2482, 2488, 2667, 463, 382],
    [..._classPrefix12, 2540, 2335, 729, 2091, 2583, 709, 461, 546],
    [..._classPrefix12, 2621, 2538, 2335, 459, 729, 711],
    [..._classPrefix12, 2618, 2531, 2335, 465, 729, 713, 544],
  ];
  static const List<int> _classPrefix0 = [2511, 1908, 2579, 1926, 1931, 2801, 2563, 953, 1498, 1491, 2577, 2320, 2323, 2325, 1476, 1481, 1053, 1055, 471, 473, 1400, 782, 1404, 796, 784, 778, 777, 1396, 793];
  static const List<int> _classPrefix1 = [..._classPrefix0, 1390, 1387, 1388, 1403, 1402, 789, 786, 787, 792, 791, 1052];
  static const List<int> _classPrefix2 = [..._classPrefix1, 970];
  static const List<int> _classPrefix3 = [..._classPrefix2, 897, 2703, 2523, 2527, 1851, 705];
  static const List<int> _classPrefix4 = [..._classPrefix2, 946, 2703, 2523, 2527, 1851, 705];
  static const List<int> _classPrefix5 = [..._classPrefix2, 904, 2703, 2523, 2527, 1851, 705];
  static const List<int> _classPrefix6 = [..._classPrefix1, 967, 923];
  static const List<int> _classPrefix7 = [..._classPrefix6, 2679, 1850, 704];
  static const List<int> _classPrefix8 = [..._classPrefix6, 2675, 1850, 704];
  static const List<int> _classPrefix9 = [..._classPrefix1, 975, 945, 2679, 1841, 702];
  static const List<int> _classPrefix10 = [..._classPrefix0, 1388, 1403, 1402, 787, 792, 791, 1052, 975, 945];
  static const List<int> _classPrefix11 = [..._classPrefix10, 2679, 1841, 702];
  static const List<int> _classPrefix12 = [..._classPrefix10, 2685, 1840, 701, 797, 1316, 1391, 1389, 790, 788];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    ..._combinationBlock0,
    ..._combinationBlock0,
    [8, 1, 2],
    [8, 1, 2],
    [8, 1, 2],
    [9, 1, 2],
    [10, 1, 2],
    [11, 1, 2],
    [12, 1, 2],
    [11, 1, 2],
    [13, 1, 2],
    [14, 1, 2],
    [14, 1, 2],
    [14, 1, 2],
    [15, 1, 2],
    [16, 1, 2],
    [17, 1, 2],
    [18, 1, 2],
    [17, 1, 2],
    [19, 1, 2],
    ..._combinationBlock1,
    ..._combinationBlock1,
    ..._combinationBlock1,
    ..._combinationBlock1,
    ..._combinationBlock1,
    ..._combinationBlock2,
    ..._combinationBlock2,
    [32, 1, 2],
    [32, 1, 2],
    [32, 1, 2],
    [33, 1, 2],
    [34, 1, 2],
    [35, 1, 2],
    [36, 1, 2],
    [35, 1, 2],
    [37, 1, 2],
    [38, 1, 2],
    [38, 1, 2],
    [38, 1, 2],
    [39, 1, 2],
    [40, 1, 2],
    [41, 1, 2],
    [42, 1, 2],
    [41, 1, 2],
    [43, 1, 2],
  ];

  static const List<List<int>> _combinationBlock0 = [
    [0, 1, 2],
    [0, 1, 2],
    [0, 1, 2],
    [3, 1, 2],
    [4, 1, 2],
    [5, 1, 2],
    [6, 1, 2],
    [5, 1, 2],
    [7, 1, 2],
  ];

  static const List<List<int>> _combinationBlock1 = [
    [20, 1, 2],
    [20, 1, 2],
    [20, 1, 2],
    [21, 1, 2],
    [22, 1, 2],
    [23, 1, 2],
    [24, 1, 2],
    [23, 1, 2],
    [25, 1, 2],
  ];

  static const List<List<int>> _combinationBlock2 = [
    [26, 1, 2],
    [26, 1, 2],
    [26, 1, 2],
    [27, 1, 2],
    [28, 1, 2],
    [29, 1, 2],
    [30, 1, 2],
    [29, 1, 2],
    [31, 1, 2],
  ];
}
