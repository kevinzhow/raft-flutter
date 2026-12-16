// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `appRail`.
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
    [1518, 2782, 1523, 2045, 2931, 1016, 1014, 971, 2849, 2719, 653],
    [2665, 1518, 2970, 2741, 2045, 2050, 1780, 1002, 1014, 646],
    [1518, 2970, 1519, 1523, 2045, 2646, 1585, 2609, 2491, 1513, 650, 645, 2228, 2257, 2226, 789, 776, 786, 801, 796, 772, 775],
    [1518, 2970, 2741, 1523, 2045, 2050, 1815, 1585, 2491, 648, 2228, 2249],
    [2665, 2023, 2741, 2045, 2050, 2460, 1474, 1472, 499, 2746, 2696, 1001, 1023, 2849, 505, 1935, 734, 1133, 1132, 1136, 1137, 1140, 2376, 1558, 652],
    [2665, 2023, 2045, 2050],
    [2784],
    [729, 200, 205, 2023, 2045, 2050, 1797, 2313, 2704, 2628, 2719, 942, 2867, 2029, 2035, 2675, 2682, 1573, 2820, 1568, 2802],
    [2569, 729, 205, 200],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8],
  ];
}
