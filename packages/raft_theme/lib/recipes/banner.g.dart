// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `banner`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `status` axis of `banner`; `css` is the value as written in the raft-ui source.
enum RaftBannerRecipeStatus {
  default_('default'), destructive('destructive'), warning('warning'), info('info'), success('success');
  const RaftBannerRecipeStatus(this.css); final String css;
}

/// `size` axis of `banner` (default `md`); `css` is the value as written in the raft-ui source.
enum RaftBannerRecipeSize {
  sm('sm'), md('md'), lg('lg');
  const RaftBannerRecipeSize(this.css); final String css;
}

/// Resolved slots of [RaftBannerRecipe].
class RaftBannerRecipeStyle {
  const RaftBannerRecipeStyle({
    required this.root, required this.title, required this.description, required this.action,
    required this.close});
  final RaftSlotStyle root, title, description, action, close;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'title': title, 'description': description, 'action': action, 'close': close};
}

/// raft-ui recipe `banner` (`dist/components/banner/banner.mjs`, index.mjs:19978).
///
/// Used by: Banner, BannerAction, BannerClose, BannerDescription, BannerTitle.
abstract final class RaftBannerRecipe {
  static const String recipeName = 'banner';
  static const List<String> slotNames = ['root', 'title', 'description', 'action', 'close'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('status', ['default', 'destructive', 'warning', 'info', 'success'], null, true),
    RaftRecipeAxis('size', ['sm', 'md', 'lg'], 'md', false)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftBannerRecipeStyle resolve({
    RaftBannerRecipeStatus? status, RaftBannerRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([status?.css, size?.css], states, tokens);
    return RaftBannerRecipeStyle(root: s[0], title: s[1], description: s[2], action: s[3], close: s[4]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [..._classPrefix1, 1604, 2639, 2653, 1855, 1851, 372, 383, 528, 1836],
    [2314, 2987, 2850, 2716, 1572, 1048, 266],
    [2314, 2987, 1578, 2850, 1048, 2715],
    [2350, 1522, 2748, 1531, 2049, 2055, 1590, 2734, 1048, 1044, 268, 267, 272, 271, 270, 269, 273],
    [1053, 2716, 2734, 198, 183],
    [..._classPrefix2, 2640, 2655],
    [..._classPrefix2, 2641, 2656],
    [..._classPrefix1, 956, 1604, 2639, 2653, 1855, 1851, 372, 383, 528, 1836],
    [..._classPrefix3, 2640, 2655],
    [..._classPrefix3, 2641, 2656],
    [..._classPrefix1, 954, 1604, 2639, 2653, 1855, 1851, 372, 383, 528, 1836],
    [..._classPrefix4, 2640, 2655],
    [..._classPrefix4, 2641, 2656],
    [..._classPrefix1, 999, 1604, 2639, 2653, 1855, 1851, 372, 383, 528, 1836],
    [..._classPrefix5, 2640, 2655],
    [..._classPrefix5, 2641, 2656],
    [..._classPrefix1, 969, 1604, 2639, 2653, 1855, 1851, 372, 383, 528, 1836],
    [..._classPrefix6, 2640, 2655],
    [..._classPrefix6, 2641, 2656],
    [..._classPrefix1, 991, 1604, 2639, 2653, 1855, 1851, 372, 383, 528, 1836],
    [..._classPrefix7, 2640, 2655],
    [..._classPrefix7, 2641, 2656],
  ];
  static const List<int> _classPrefix0 = [1737, 213, 1615, 1609, 364, 378, 129, 136, 2977, 1621, 2051];
  static const List<int> _classPrefix1 = [..._classPrefix0, 2702, 1004, 1579, 2840, 2850, 2684, 2687, 2686, 376, 388, 131, 134, 138, 132, 1854, 1850, 1838, 1837, 1831];
  static const List<int> _classPrefix2 = [..._classPrefix0, 1605, 2702, 1004, 1579, 2840, 2850, 2684, 2687, 2686, 1856, 1852, 376, 384, 388, 373, 131, 134, 138, 132, 1854, 1850, 1838, 1837, 1831];
  static const List<int> _classPrefix3 = [..._classPrefix2, 956];
  static const List<int> _classPrefix4 = [..._classPrefix2, 954];
  static const List<int> _classPrefix5 = [..._classPrefix2, 999];
  static const List<int> _classPrefix6 = [..._classPrefix2, 969];
  static const List<int> _classPrefix7 = [..._classPrefix2, 991];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4], [5, 1, 2, 3, 4], [6, 1, 2, 3, 4], [7, 1, 2, 3, 4], [8, 1, 2, 3, 4], [9, 1, 2, 3, 4],
    [10, 1, 2, 3, 4], [11, 1, 2, 3, 4], [12, 1, 2, 3, 4], [13, 1, 2, 3, 4], [14, 1, 2, 3, 4],
    [15, 1, 2, 3, 4], [16, 1, 2, 3, 4], [17, 1, 2, 3, 4], [18, 1, 2, 3, 4], [19, 1, 2, 3, 4],
    [20, 1, 2, 3, 4], [21, 1, 2, 3, 4],
  ];
}
