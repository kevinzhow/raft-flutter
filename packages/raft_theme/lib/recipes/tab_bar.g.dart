// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `tabBar`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftTabBarRecipe].
class RaftTabBarRecipeStyle {
  const RaftTabBarRecipeStyle({
    required this.root, required this.area, required this.tabs, required this.list, required this.divider,
    required this.dropLine, required this.overflow, required this.overflowCount, required this.overflowMenu,
    required this.itemIcon, required this.itemLabel});
  final RaftSlotStyle
    root, area, tabs, list, divider, dropLine, overflow, overflowCount, overflowMenu, itemIcon, itemLabel;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'area': area, 'tabs': tabs, 'list': list, 'divider': divider, 'dropLine': dropLine,
    'overflow': overflow, 'overflowCount': overflowCount, 'overflowMenu': overflowMenu, 'itemIcon': itemIcon,
    'itemLabel': itemLabel};
}

/// raft-ui recipe `tabBar` (`dist/components/tab-bar/tab-bar.recipe.mjs`, index.mjs:34417).
///
/// Used by: TabBar.
abstract final class RaftTabBarRecipe {
  static const String recipeName = 'tabBar';
  static const List<String> slotNames = [
    'root', 'area', 'tabs', 'list', 'divider', 'dropLine', 'overflow', 'overflowCount', 'overflowMenu',
    'itemIcon', 'itemLabel'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftTabBarRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftTabBarRecipeStyle(
      root: s[0], area: s[1], tabs: s[2], list: s[3], divider: s[4], dropLine: s[5], overflow: s[6],
      overflowCount: s[7], overflowMenu: s[8], itemIcon: s[9], itemLabel: s[10]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1762, 1518, 1780, 2739, 2310, 2741, 2045, 1584, 1002, 1014, 968, 2579, 2510],
    [2665, 183, 1518, 2310, 1519, 2728, 2465, 2513],
    [2967, 2310, 1520, 2725],
    [2960],
    [2354, 1799, 2972, 2741, 2725, 977],
    [2569, 729, 2041, 2934, 2699, 955],
    [2665, 2741, 1584, 2630],
    [1573, 2861],
    [2146, 2319],
    [1518, 2741, 503],
    [2310, 1519, 2920],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10],
  ];
}
