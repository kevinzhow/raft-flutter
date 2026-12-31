// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `buttonVariants`.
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
    [..._classPrefix3, 1824, 1590, 2703, 2639, 2648, 2844, 1880, 1877, 487, 411, 770, 786, 766, 2222],
    [2672, 3000, 2027, 2314, 2174, 2049, 2054, 1598, 1110],
    [2573, 733, 2029, 3000, 1522, 2049, 2054],
    [..._classPrefix3, 1821, 1589, 2694, 2637, 2648, 2841, 486, 410, 770, 786, 767, 2222],
    [..._classPrefix3, 1820, 1590, 2693, 2641, 2648, 2875, 1881, 1878, 491, 412, 770, 786, 768],
    [..._classPrefix3, 1822, 1590, 2703, 2642, 2648, 2838, 491, 412],
    [..._classPrefix3, 2788, 2703, 2479, 491, 770, 751, 2220],
    [..._classPrefix3, 2790, 2701, 2479, 487, 770, 750],
    [..._classPrefix3, 2787, 2693, 2479, 493, 770, 752],
    [..._classPrefix4, 1824, 1590, 2703, 2639, 2648, 2844, 1880, 1877, 487, 411, 770, 786, 766, 2222],
    [..._classPrefix4, 1821, 1589, 2694, 2637, 2648, 2841, 486, 410, 770, 786, 767, 2222],
    [..._classPrefix4, 1820, 1590, 2693, 2641, 2648, 2875, 1881, 1878, 491, 412, 770, 786, 768],
    [..._classPrefix4, 1822, 1590, 2703, 2642, 2648, 2838, 491, 412],
    [..._classPrefix4, 2788, 2703, 2479, 491, 770, 751, 2220],
    [..._classPrefix4, 2790, 2701, 2479, 487, 770, 750],
    [..._classPrefix4, 2787, 2693, 2479, 493, 770, 752],
    [..._classPrefix5, 1824, 1590, 2703, 2639, 2648, 2844, 1880, 1877, 487, 411, 770, 786, 766, 2222],
    [..._classPrefix5, 1821, 1589, 2694, 2637, 2648, 2841, 486, 410, 770, 786, 767, 2222],
    [..._classPrefix5, 1820, 1590, 2693, 2641, 2648, 2875, 1881, 1878, 491, 412, 770, 786, 768],
    [..._classPrefix5, 1822, 1590, 2703, 2642, 2648, 2838, 491, 412],
    [..._classPrefix5, 2788, 2703, 2479, 491, 770, 751, 2220],
    [..._classPrefix5, 2790, 2701, 2479, 487, 770, 750],
    [..._classPrefix5, 2787, 2693, 2479, 493, 770, 752],
    [..._classPrefix7, 1824, 1590, 2703, 2639, 2648, 2844, 1880, 1877, 487, 411, 770, 786, 766, 2222],
    [..._classPrefix7, 1821, 1589, 2694, 2637, 2648, 2841, 486, 410, 770, 786, 767, 2222],
    [..._classPrefix7, 1820, 1590, 2693, 2641, 2648, 2875, 1881, 1878, 491, 412, 770, 786, 768],
    [..._classPrefix7, 1822, 1590, 2703, 2642, 2648, 2838, 491, 412],
    [..._classPrefix7, 2788, 2703, 2479, 491, 770, 751, 2220],
    [..._classPrefix7, 2790, 2701, 2479, 487, 770, 750],
    [..._classPrefix7, 2787, 2693, 2479, 493, 770, 752],
    [..._classPrefix8, 1824, 1590, 2703, 2639, 2648, 2844, 1880, 1877, 487, 411, 770, 786, 766, 2222],
    [..._classPrefix8, 1821, 1589, 2694, 2637, 2648, 2841, 486, 410, 770, 786, 767, 2222],
    [..._classPrefix8, 1820, 1590, 2693, 2641, 2648, 2875, 1881, 1878, 491, 412, 770, 786, 768],
    [..._classPrefix8, 1822, 1590, 2703, 2642, 2648, 2838, 491, 412],
    [..._classPrefix8, 2788, 2703, 2479, 491, 770, 751, 2220],
    [..._classPrefix8, 2790, 2701, 2479, 487, 770, 750],
    [..._classPrefix8, 2787, 2693, 2479, 493, 770, 752],
    [..._classPrefix9, 1824, 1590, 2703, 2639, 2648, 2844, 1880, 1877, 487, 411, 770, 786, 766, 2222, 2021, 2020, 2022, 2018, 2023, 2019, 582, 1879],
    [..._classPrefix9, 1821, 1589, 2694, 2637, 2648, 2841, 486, 410, 770, 786, 767, 2222],
    [..._classPrefix9, 1820, 1590, 2693, 2641, 2648, 2875, 1881, 1878, 491, 412, 770, 786, 768, 2021, 2020, 2022, 2018, 2023, 2019],
    [..._classPrefix9, 1822, 1590, 2703, 2642, 2648, 2838, 491, 412, 2021, 2020, 2022, 2018, 2023, 2019],
    [..._classPrefix11, 2788, 2703, 2479, 491, 770, 751, 2220, 1469, 1467, 832, 830, 573],
    [..._classPrefix11, 2790, 2701, 2479, 487, 770, 750, 1469, 1467, 832, 830, 575],
    [..._classPrefix11, 2787, 2693, 2479, 493, 770, 752, 1469, 1467, 832, 830, 572],
    [..._classPrefix12, 1590, 2703, 2648, 1880, 1877, 487, 411, 770, 786, 2222, 1778, 2638, 2875, 764],
    [..._classPrefix12, 1821, 1589, 2694, 2637, 2648, 2841, 486, 410, 770, 786, 767, 2222],
    [..._classPrefix12, 1820, 1590, 2693, 2641, 2648, 2875, 1881, 1878, 491, 412, 770, 786, 768],
    [..._classPrefix12, 1822, 1590, 2703, 2642, 2648, 2838, 491, 412],
    [..._classPrefix12, 2703, 2479, 770, 2220, 2752, 748, 489, 574],
    [..._classPrefix12, 2790, 2701, 2479, 487, 770, 750],
    [..._classPrefix12, 2787, 2693, 2479, 493, 770, 752, 572],
  ];
  static const List<int> _classPrefix0 = [2672, 2027, 2748, 2049, 2054, 2981, 2726, 1005, 1579, 1572, 2744, 2462, 2465, 2467, 1557, 1562, 1109, 1111, 499, 501, 1478, 824, 1482, 838, 826, 820, 819, 1474, 835];
  static const List<int> _classPrefix1 = [..._classPrefix0, 1468, 1465, 1466, 1481, 1480, 831, 828, 829, 834, 833, 1108];
  static const List<int> _classPrefix2 = [..._classPrefix1, 1022];
  static const List<int> _classPrefix3 = [..._classPrefix2, 946, 2874, 2685, 2689, 1950, 743, 2450];
  static const List<int> _classPrefix4 = [..._classPrefix2, 998, 2874, 2685, 2689, 1950, 743, 2450];
  static const List<int> _classPrefix5 = [..._classPrefix2, 953, 2874, 2685, 2689, 1950, 743, 2450];
  static const List<int> _classPrefix6 = [..._classPrefix1, 1019, 973];
  static const List<int> _classPrefix7 = [..._classPrefix6, 2850, 1949, 742, 2449];
  static const List<int> _classPrefix8 = [..._classPrefix6, 2846, 1949, 742, 2449];
  static const List<int> _classPrefix9 = [..._classPrefix1, 1027, 997, 2850, 1940, 739, 2448];
  static const List<int> _classPrefix10 = [..._classPrefix0, 1466, 1481, 1480, 829, 834, 833, 1108, 1027, 997];
  static const List<int> _classPrefix11 = [..._classPrefix10, 2850, 1940, 739, 2448];
  static const List<int> _classPrefix12 = [..._classPrefix10, 2856, 1939, 738, 2447, 1469, 1467, 832, 830];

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
