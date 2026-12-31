// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `appRail`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftAppRailRecipe].
class RaftAppRailRecipeStyle {
  const RaftAppRailRecipeStyle({
    required this.root, required this.header, required this.nav, required this.footer, required this.item,
    required this.itemIcon, required this.itemLabel, required this.itemBadge, required this.itemIndicator});
  final RaftSlotStyle root, header, nav, footer, item, itemIcon, itemLabel, itemBadge, itemIndicator;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'header': header, 'nav': nav, 'footer': footer, 'item': item, 'itemIcon': itemIcon,
    'itemLabel': itemLabel, 'itemBadge': itemBadge, 'itemIndicator': itemIndicator};
}

/// raft-ui recipe `appRail` (`dist/components/app-rail/app-rail.recipe.mjs`, index.mjs:4764).
///
/// Used by: AppRailFooter, AppRailHeader, AppRailItem, AppRailItemBadge, AppRailItemIcon, AppRailItemIndicator, AppRailItemLabel, AppRailNav, AppRailRoot.
abstract final class RaftAppRailRecipe {
  static const String recipeName = 'appRail';
  static const List<String> slotNames = [
    'root', 'header', 'nav', 'footer', 'item', 'itemIcon', 'itemLabel', 'itemBadge', 'itemIndicator'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftAppRailRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftAppRailRecipeStyle(
      root: s[0], header: s[1], nav: s[2], footer: s[3], item: s[4], itemIcon: s[5], itemLabel: s[6],
      itemBadge: s[7], itemIndicator: s[8]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1522, 2789, 1527, 2049, 2938, 1020, 1018, 975, 2856, 2726, 655],
    [2672, 1522, 2977, 2748, 2049, 2054, 1784, 1006, 1018, 648],
    [1522, 2977, 1523, 1527, 2049, 2653, 1589, 2616, 2495, 1517, 652, 647, 2232, 2261, 2230, 793, 780, 790, 805, 800, 776, 779],
    [1522, 2977, 2748, 1527, 2049, 2054, 1819, 1589, 2495, 650, 2232, 2253],
    [2672, 2027, 2748, 2049, 2054, 2464, 1478, 1476, 501, 2753, 2703, 1005, 1027, 2856, 507, 1939, 738, 1137, 1136, 1140, 1141, 1144, 2380, 1562, 654],
    [2672, 2027, 2049, 2054],
    [2791],
    [733, 201, 206, 2027, 2049, 2054, 1801, 2317, 2711, 2635, 2726, 946, 2874, 2033, 2039, 2682, 2689, 1577, 2827, 1572, 2809],
    [2573, 733, 206, 201],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8],
  ];
}
