// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `buttonVariants`.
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
    xs('xs'), sm('sm'), md('md'), compact('compact'), lg('lg'), xl('xl'), iconXs('icon-xs'),
    iconSm('icon-sm'), iconMd('icon-md'), iconLg('icon-lg');
  const RaftButtonRecipeSize(this.css); final String css;
}

/// Resolved slots of [RaftButtonRecipe].
class RaftButtonRecipeStyle {
  const RaftButtonRecipeStyle({required this.root, required this.content, required this.loadingIndicator});
  final RaftSlotStyle root, content, loadingIndicator;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'content': content, 'loadingIndicator': loadingIndicator};
}

/// raft-ui recipe `buttonVariants` (`dist/components/button/button.mjs`, index.mjs:881).
///
/// Used by: Button, MessageListJumpPill, MessageListJumpPillDismiss.
abstract final class RaftButtonRecipe {
  static const String recipeName = 'buttonVariants';
  static const List<String> slotNames = ['root', 'content', 'loadingIndicator'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('variant', ['primary', 'accent', 'warning', 'danger', 'default', 'outline', 'information', 'muted', 'success', 'danger-secondary', 'danger-outline', 'ghost', 'on-frame'], 'default', false),
    RaftRecipeAxis('size', ['xs', 'sm', 'md', 'compact', 'lg', 'xl', 'icon-xs', 'icon-sm', 'icon-md', 'icon-lg'], 'md', false)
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
    [..._classPrefix3, 1820, 1586, 2696, 2632, 2641, 2837, 1876, 1873, 485, 409, 766, 782, 762, 2218],
    [2665, 2993, 2023, 2310, 2170, 2045, 2050, 1594, 1106],
    [2569, 729, 2025, 2993, 1518, 2045, 2050],
    [..._classPrefix3, 1817, 1585, 2687, 2630, 2641, 2834, 484, 408, 766, 782, 763, 2218],
    [..._classPrefix3, 1816, 1586, 2686, 2634, 2641, 2868, 1877, 1874, 489, 410, 766, 782, 764],
    [..._classPrefix3, 1818, 1586, 2696, 2635, 2641, 2831, 489, 410],
    [..._classPrefix3, 2781, 2696, 2475, 489, 766, 747, 2216],
    [..._classPrefix3, 2783, 2694, 2475, 485, 766, 746],
    [..._classPrefix3, 2780, 2686, 2475, 491, 766, 748],
    [..._classPrefix4, 1820, 1586, 2696, 2632, 2641, 2837, 1876, 1873, 485, 409, 766, 782, 762, 2218],
    [..._classPrefix4, 1817, 1585, 2687, 2630, 2641, 2834, 484, 408, 766, 782, 763, 2218],
    [..._classPrefix4, 1816, 1586, 2686, 2634, 2641, 2868, 1877, 1874, 489, 410, 766, 782, 764],
    [..._classPrefix4, 1818, 1586, 2696, 2635, 2641, 2831, 489, 410],
    [..._classPrefix4, 2781, 2696, 2475, 489, 766, 747, 2216],
    [..._classPrefix4, 2783, 2694, 2475, 485, 766, 746],
    [..._classPrefix4, 2780, 2686, 2475, 491, 766, 748],
    [..._classPrefix5, 1820, 1586, 2696, 2632, 2641, 2837, 1876, 1873, 485, 409, 766, 782, 762, 2218],
    [..._classPrefix5, 1817, 1585, 2687, 2630, 2641, 2834, 484, 408, 766, 782, 763, 2218],
    [..._classPrefix5, 1816, 1586, 2686, 2634, 2641, 2868, 1877, 1874, 489, 410, 766, 782, 764],
    [..._classPrefix5, 1818, 1586, 2696, 2635, 2641, 2831, 489, 410],
    [..._classPrefix5, 2781, 2696, 2475, 489, 766, 747, 2216],
    [..._classPrefix5, 2783, 2694, 2475, 485, 766, 746],
    [..._classPrefix5, 2780, 2686, 2475, 491, 766, 748],
    [..._classPrefix7, 1820, 1586, 2696, 2632, 2641, 2837, 1876, 1873, 485, 409, 766, 782, 762, 2218],
    [..._classPrefix7, 1817, 1585, 2687, 2630, 2641, 2834, 484, 408, 766, 782, 763, 2218],
    [..._classPrefix7, 1816, 1586, 2686, 2634, 2641, 2868, 1877, 1874, 489, 410, 766, 782, 764],
    [..._classPrefix7, 1818, 1586, 2696, 2635, 2641, 2831, 489, 410],
    [..._classPrefix7, 2781, 2696, 2475, 489, 766, 747, 2216],
    [..._classPrefix7, 2783, 2694, 2475, 485, 766, 746],
    [..._classPrefix7, 2780, 2686, 2475, 491, 766, 748],
    [..._classPrefix8, 1820, 1586, 2696, 2632, 2641, 2837, 1876, 1873, 485, 409, 766, 782, 762, 2218],
    [..._classPrefix8, 1817, 1585, 2687, 2630, 2641, 2834, 484, 408, 766, 782, 763, 2218],
    [..._classPrefix8, 1816, 1586, 2686, 2634, 2641, 2868, 1877, 1874, 489, 410, 766, 782, 764],
    [..._classPrefix8, 1818, 1586, 2696, 2635, 2641, 2831, 489, 410],
    [..._classPrefix8, 2781, 2696, 2475, 489, 766, 747, 2216],
    [..._classPrefix8, 2783, 2694, 2475, 485, 766, 746],
    [..._classPrefix8, 2780, 2686, 2475, 491, 766, 748],
    [..._classPrefix9, 1820, 1586, 2696, 2632, 2641, 2837, 1876, 1873, 485, 409, 766, 782, 762, 2218, 2017, 2016, 2018, 2014, 2019, 2015, 580, 1875],
    [..._classPrefix9, 1817, 1585, 2687, 2630, 2641, 2834, 484, 408, 766, 782, 763, 2218],
    [..._classPrefix9, 1816, 1586, 2686, 2634, 2641, 2868, 1877, 1874, 489, 410, 766, 782, 764, 2017, 2016, 2018, 2014, 2019, 2015],
    [..._classPrefix9, 1818, 1586, 2696, 2635, 2641, 2831, 489, 410, 2017, 2016, 2018, 2014, 2019, 2015],
    [..._classPrefix11, 2781, 2696, 2475, 489, 766, 747, 2216, 1465, 1463, 828, 826, 571],
    [..._classPrefix11, 2783, 2694, 2475, 485, 766, 746, 1465, 1463, 828, 826, 573],
    [..._classPrefix11, 2780, 2686, 2475, 491, 766, 748, 1465, 1463, 828, 826, 570],
    [..._classPrefix12, 1586, 2696, 2641, 1876, 1873, 485, 409, 766, 782, 2218, 1774, 2631, 2868, 760],
    [..._classPrefix12, 1817, 1585, 2687, 2630, 2641, 2834, 484, 408, 766, 782, 763, 2218],
    [..._classPrefix12, 1816, 1586, 2686, 2634, 2641, 2868, 1877, 1874, 489, 410, 766, 782, 764],
    [..._classPrefix12, 1818, 1586, 2696, 2635, 2641, 2831, 489, 410],
    [..._classPrefix12, 2696, 2475, 766, 2216, 2745, 744, 487, 572],
    [..._classPrefix12, 2783, 2694, 2475, 485, 766, 746],
    [..._classPrefix12, 2780, 2686, 2475, 491, 766, 748, 570],
  ];
  static const List<int> _classPrefix0 = [2665, 2023, 2741, 2045, 2050, 2974, 2719, 1001, 1575, 1568, 2737, 2458, 2461, 2463, 1553, 1558, 1105, 1107, 497, 499, 1474, 820, 1478, 834, 822, 816, 815, 1470, 831];
  static const List<int> _classPrefix1 = [..._classPrefix0, 1464, 1461, 1462, 1477, 1476, 827, 824, 825, 830, 829, 1104];
  static const List<int> _classPrefix2 = [..._classPrefix1, 1018];
  static const List<int> _classPrefix3 = [..._classPrefix2, 942, 2867, 2678, 2682, 1946, 739, 2446];
  static const List<int> _classPrefix4 = [..._classPrefix2, 994, 2867, 2678, 2682, 1946, 739, 2446];
  static const List<int> _classPrefix5 = [..._classPrefix2, 949, 2867, 2678, 2682, 1946, 739, 2446];
  static const List<int> _classPrefix6 = [..._classPrefix1, 1015, 969];
  static const List<int> _classPrefix7 = [..._classPrefix6, 2843, 1945, 738, 2445];
  static const List<int> _classPrefix8 = [..._classPrefix6, 2839, 1945, 738, 2445];
  static const List<int> _classPrefix9 = [..._classPrefix1, 1023, 993, 2843, 1936, 735, 2444];
  static const List<int> _classPrefix10 = [..._classPrefix0, 1462, 1477, 1476, 825, 830, 829, 1104, 1023, 993];
  static const List<int> _classPrefix11 = [..._classPrefix10, 2843, 1936, 735, 2444];
  static const List<int> _classPrefix12 = [..._classPrefix10, 2849, 1935, 734, 2443, 1465, 1463, 828, 826];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    ..._combinationBlock0,
    ..._combinationBlock0,
    [9, 1, 2],
    [9, 1, 2],
    [9, 1, 2],
    [10, 1, 2],
    [11, 1, 2],
    [12, 1, 2],
    [13, 1, 2],
    [14, 1, 2],
    [13, 1, 2],
    [15, 1, 2],
    [16, 1, 2],
    [16, 1, 2],
    [16, 1, 2],
    [17, 1, 2],
    [18, 1, 2],
    [19, 1, 2],
    [20, 1, 2],
    [21, 1, 2],
    [20, 1, 2],
    [22, 1, 2],
    ..._combinationBlock1,
    ..._combinationBlock1,
    ..._combinationBlock1,
    ..._combinationBlock1,
    ..._combinationBlock1,
    ..._combinationBlock2,
    ..._combinationBlock2,
    [37, 1, 2],
    [37, 1, 2],
    [37, 1, 2],
    [38, 1, 2],
    [39, 1, 2],
    [40, 1, 2],
    [41, 1, 2],
    [42, 1, 2],
    [41, 1, 2],
    [43, 1, 2],
    [44, 1, 2],
    [44, 1, 2],
    [44, 1, 2],
    [45, 1, 2],
    [46, 1, 2],
    [47, 1, 2],
    [48, 1, 2],
    [49, 1, 2],
    [48, 1, 2],
    [50, 1, 2],
  ];

  static const List<List<int>> _combinationBlock0 = [
    [0, 1, 2],
    [0, 1, 2],
    [0, 1, 2],
    [3, 1, 2],
    [4, 1, 2],
    [5, 1, 2],
    [6, 1, 2],
    [7, 1, 2],
    [6, 1, 2],
    [8, 1, 2],
  ];

  static const List<List<int>> _combinationBlock1 = [
    [23, 1, 2],
    [23, 1, 2],
    [23, 1, 2],
    [24, 1, 2],
    [25, 1, 2],
    [26, 1, 2],
    [27, 1, 2],
    [28, 1, 2],
    [27, 1, 2],
    [29, 1, 2],
  ];

  static const List<List<int>> _combinationBlock2 = [
    [30, 1, 2],
    [30, 1, 2],
    [30, 1, 2],
    [31, 1, 2],
    [32, 1, 2],
    [33, 1, 2],
    [34, 1, 2],
    [35, 1, 2],
    [34, 1, 2],
    [36, 1, 2],
  ];
}
