// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `tabBar`.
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

/// raft-ui recipe `tabBar` (`dist/components/tab-bar/tab-bar.recipe.mjs`, index.mjs:34422).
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
    [1766, 1522, 1784, 2746, 2314, 2748, 2049, 1588, 1006, 1018, 972, 2586, 2514],
    [2672, 184, 1522, 2314, 1523, 2735, 2469, 2517],
    [2974, 2314, 1524, 2732],
    [2967],
    [2358, 1803, 2979, 2748, 2732, 981],
    [2573, 733, 2045, 2941, 2706, 959],
    [2672, 2748, 1588, 2637],
    [1577, 2868],
    [2150, 2323],
    [1522, 2748, 505],
    [2314, 1523, 2927],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10],
  ];
}
