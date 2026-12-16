// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `sidebarItemRecipe`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftSidebarItemRecipe].
class RaftSidebarItemRecipeStyle {
  const RaftSidebarItemRecipeStyle({
    required this.sidebarItem, required this.sidebarItemIcon, required this.sidebarItemChannelIcon,
    required this.sidebarItemContent, required this.sidebarItemTitle, required this.sidebarItemSubtitle,
    required this.sidebarItemMeta, required this.sidebarItemStatus, required this.sidebarItemIndicator,
    required this.sidebarItemMetaIcon, required this.sidebarItemAside, required this.sidebarItemCount,
    required this.sidebarItemCountSeparator, required this.sidebarItemThreadCount});
  final RaftSlotStyle
    sidebarItem, sidebarItemIcon, sidebarItemChannelIcon, sidebarItemContent, sidebarItemTitle,
    sidebarItemSubtitle, sidebarItemMeta, sidebarItemStatus, sidebarItemIndicator, sidebarItemMetaIcon,
    sidebarItemAside, sidebarItemCount, sidebarItemCountSeparator, sidebarItemThreadCount;
  Map<String, RaftSlotStyle> get slots => {
    'sidebarItem': sidebarItem, 'sidebarItemIcon': sidebarItemIcon,
    'sidebarItemChannelIcon': sidebarItemChannelIcon, 'sidebarItemContent': sidebarItemContent,
    'sidebarItemTitle': sidebarItemTitle, 'sidebarItemSubtitle': sidebarItemSubtitle,
    'sidebarItemMeta': sidebarItemMeta, 'sidebarItemStatus': sidebarItemStatus,
    'sidebarItemIndicator': sidebarItemIndicator, 'sidebarItemMetaIcon': sidebarItemMetaIcon,
    'sidebarItemAside': sidebarItemAside, 'sidebarItemCount': sidebarItemCount,
    'sidebarItemCountSeparator': sidebarItemCountSeparator, 'sidebarItemThreadCount': sidebarItemThreadCount};
}

/// raft-ui recipe `sidebarItemRecipe` (`dist/components/sidebar/sidebar-item.recipe.mjs`, index.mjs:5397).
///
/// Used by: SidebarItem, SidebarItemAside, SidebarItemChannelIcon, SidebarItemContent, SidebarItemCount, SidebarItemCountSeparator, SidebarItemIcon, SidebarItemIndicator, SidebarItemMeta, SidebarItemMetaIcon, SidebarItemStatus, SidebarItemSubtitle, SidebarItemThreadCount, SidebarItemTitle.
abstract final class RaftSidebarItemRecipe {
  static const String recipeName = 'sidebarItemRecipe';
  static const List<String> slotNames = [
    'sidebarItem', 'sidebarItemIcon', 'sidebarItemChannelIcon', 'sidebarItemContent', 'sidebarItemTitle',
    'sidebarItemSubtitle', 'sidebarItemMeta', 'sidebarItemStatus', 'sidebarItemIndicator',
    'sidebarItemMetaIcon', 'sidebarItemAside', 'sidebarItemCount', 'sidebarItemCountSeparator',
    'sidebarItemThreadCount'
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('interactive', ['true', 'false'], 'true', false),
    RaftRecipeAxis('wrap', ['false', 'true'], 'false', false),
    RaftRecipeAxis('stacked', ['false', 'true'], 'false', false)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftSidebarItemRecipeStyle resolve({
    bool? interactive, bool? wrap, bool? stacked, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([interactive?.toString(), wrap?.toString(), stacked?.toString()], states, tokens);
    return RaftSidebarItemRecipeStyle(
      sidebarItem: s[0], sidebarItemIcon: s[1], sidebarItemChannelIcon: s[2], sidebarItemContent: s[3],
      sidebarItemTitle: s[4], sidebarItemSubtitle: s[5], sidebarItemMeta: s[6], sidebarItemStatus: s[7],
      sidebarItemIndicator: s[8], sidebarItemMetaIcon: s[9], sidebarItemAside: s[10], sidebarItemCount: s[11],
      sidebarItemCountSeparator: s[12], sidebarItemThreadCount: s[13]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [..._classPrefix0, 2384, 2383, 2385, 2381, 2382, 1215, 2379, 2380, 1228],
    [1518, 2741, 2045, 2050, 376, 2770, 2268, 2845, 381, 385, 1684],
    [1518, 2741, 2045, 2050, 499, 2770, 2268, 2845, 503, 515, 1684],
    [1845, 2310, 1518, 1519, 2044, 1584, 2858],
    [997, 2310, 2740, 2920, 1677],
    [997, 2310, 1519, 2920, 2742, 2842, 1574, 2848, 1684],
    [2328, 2741, 2918, 2135, 1682, 1573, 2861, 1574, 2802, 2845, 1684],
    [2741, 2023, 2045],
    [2741, 2045, 2050, 1582, 1872, 499, 519, 2762, 2317, 2704, 1000, 2475, 2719, 996, 2867, 2029, 2035, 2675, 2682, 512, 515],
    [2023, 2760, 2741, 2045, 2050, 499, 2845, 502, 1684],
    [1518, 2741, 2045, 1584],
    [2741, 1799, 2317, 2045, 2050, 1582, 2704, 1000, 2629, 2641, 1190, 941, 2867, 2029, 2035, 2675, 2682, 1573, 2861, 1568, 2802, 2900],
    [2353, 2439],
    [2023, 2044, 1583, 379, 376, 392, 375],
    [1845, 2310, 1519, 2858],
    [..._classPrefix1, 2384, 2383, 2385, 2381, 2382, 1215, 2379, 2380, 1228, 1815, 2047, 2973, 2287, 2656, 2278, 2186, 59, 60, 61, 85],
    [..._classPrefix0, 1054],
    [..._classPrefix1, 1054, 1815, 2047, 2973, 2287, 2656, 2278, 2186, 59, 60, 61, 85],
  ];
  static const List<int> _classPrefix0 = [1758, 1518, 2970, 2045, 2858, 2719, 2078, 2665, 2043, 993, 2737, 2460, 529, 530, 531, 2208, 528, 2590, 2525, 904, 862, 927, 872, 880, 893, 905, 896, 908, 873, 1778, 1586, 2701, 1000, 2641, 2801, 724, 712, 2200, 2277, 2185, 2121, 2125, 2129, 1575, 2868, 1572, 2843, 2132, 2118, 1229, 1242, 1217, 1218, 1219, 1220, 1221, 2378, 2377];
  static const List<int> _classPrefix1 = [1758, 1518, 2970, 2858, 2719, 2078, 2665, 2043, 993, 2737, 2460, 529, 530, 531, 2208, 528, 2590, 2525, 904, 862, 927, 872, 880, 893, 905, 896, 908, 873, 1586, 2701, 1000, 2801, 724, 712, 2200, 2121, 2125, 2129, 1575, 2868, 1572, 2843, 2132, 2118, 1229, 1242, 1217, 1218, 1219, 1220, 1221, 2378, 2377];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13], [0, 1, 2, 14, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13],
    [15, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13], [15, 1, 2, 14, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13],
    [16, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13], [16, 1, 2, 14, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13],
    [17, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13], [17, 1, 2, 14, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13],
  ];
}
