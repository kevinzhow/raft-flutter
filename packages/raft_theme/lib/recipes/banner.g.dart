// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `banner`.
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

/// raft-ui recipe `banner` (`dist/components/banner/banner.mjs`, index.mjs:19973).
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
    [..._classPrefix1, 1600, 2632, 2646, 1851, 1847, 370, 381, 526, 1832],
    [2310, 2980, 2843, 2709, 1568, 1044, 265],
    [2310, 2980, 1574, 2843, 1044, 2708],
    [2346, 1518, 2741, 1527, 2045, 2051, 1586, 2727, 1044, 1040, 267, 266, 271, 270, 269, 268, 272],
    [1049, 2709, 2727, 197, 182],
    [..._classPrefix2, 2633, 2648],
    [..._classPrefix2, 2634, 2649],
    [..._classPrefix1, 952, 1600, 2632, 2646, 1851, 1847, 370, 381, 526, 1832],
    [..._classPrefix3, 2633, 2648],
    [..._classPrefix3, 2634, 2649],
    [..._classPrefix1, 950, 1600, 2632, 2646, 1851, 1847, 370, 381, 526, 1832],
    [..._classPrefix4, 2633, 2648],
    [..._classPrefix4, 2634, 2649],
    [..._classPrefix1, 995, 1600, 2632, 2646, 1851, 1847, 370, 381, 526, 1832],
    [..._classPrefix5, 2633, 2648],
    [..._classPrefix5, 2634, 2649],
    [..._classPrefix1, 965, 1600, 2632, 2646, 1851, 1847, 370, 381, 526, 1832],
    [..._classPrefix6, 2633, 2648],
    [..._classPrefix6, 2634, 2649],
    [..._classPrefix1, 987, 1600, 2632, 2646, 1851, 1847, 370, 381, 526, 1832],
    [..._classPrefix7, 2633, 2648],
    [..._classPrefix7, 2634, 2649],
  ];
  static const List<int> _classPrefix0 = [1733, 212, 1611, 1605, 362, 376, 128, 135, 2970, 1617, 2047];
  static const List<int> _classPrefix1 = [..._classPrefix0, 2695, 1000, 1575, 2833, 2843, 2677, 2680, 2679, 374, 386, 130, 133, 137, 131, 1850, 1846, 1834, 1833, 1827];
  static const List<int> _classPrefix2 = [..._classPrefix0, 1601, 2695, 1000, 1575, 2833, 2843, 2677, 2680, 2679, 1852, 1848, 374, 382, 386, 371, 130, 133, 137, 131, 1850, 1846, 1834, 1833, 1827];
  static const List<int> _classPrefix3 = [..._classPrefix2, 952];
  static const List<int> _classPrefix4 = [..._classPrefix2, 950];
  static const List<int> _classPrefix5 = [..._classPrefix2, 995];
  static const List<int> _classPrefix6 = [..._classPrefix2, 965];
  static const List<int> _classPrefix7 = [..._classPrefix2, 987];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4], [5, 1, 2, 3, 4], [6, 1, 2, 3, 4], [7, 1, 2, 3, 4], [8, 1, 2, 3, 4], [9, 1, 2, 3, 4],
    [10, 1, 2, 3, 4], [11, 1, 2, 3, 4], [12, 1, 2, 3, 4], [13, 1, 2, 3, 4], [14, 1, 2, 3, 4],
    [15, 1, 2, 3, 4], [16, 1, 2, 3, 4], [17, 1, 2, 3, 4], [18, 1, 2, 3, 4], [19, 1, 2, 3, 4],
    [20, 1, 2, 3, 4], [21, 1, 2, 3, 4],
  ];
}
