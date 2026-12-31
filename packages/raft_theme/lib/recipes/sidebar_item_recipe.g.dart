// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `sidebarItemRecipe`.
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
    [..._classPrefix0, 2388, 2387, 2389, 2385, 2386, 1219, 2383, 2384, 1232],
    [1522, 2748, 2049, 2054, 378, 2777, 2272, 2852, 383, 387, 1688],
    [1522, 2748, 2049, 2054, 501, 2777, 2272, 2852, 505, 517, 1688],
    [1849, 2314, 1522, 1523, 2048, 1588, 2865],
    [1001, 2314, 2747, 2927, 1681],
    [1001, 2314, 1523, 2927, 2749, 2849, 1578, 2855, 1688],
    [2332, 2748, 2925, 2139, 1686, 1577, 2868, 1578, 2809, 2852, 1688],
    [2748, 2027, 2049],
    [2748, 2049, 2054, 1586, 1876, 501, 521, 2769, 2321, 2711, 1004, 2479, 2726, 1000, 2874, 2033, 2039, 2682, 2689, 514, 517],
    [2027, 2767, 2748, 2049, 2054, 501, 2852, 504, 1688],
    [1522, 2748, 2049, 1588],
    [2748, 1803, 2321, 2049, 2054, 1586, 2711, 1004, 2636, 2648, 1194, 945, 2874, 2033, 2039, 2682, 2689, 1577, 2868, 1572, 2809, 2907],
    [2357, 2443],
    [2027, 2048, 1587, 381, 378, 394, 377],
    [1849, 2314, 1523, 2865],
    [..._classPrefix1, 2388, 2387, 2389, 2385, 2386, 1219, 2383, 2384, 1232, 1819, 2051, 2980, 2291, 2663, 2282, 2190, 59, 60, 61, 85],
    [..._classPrefix0, 1058],
    [..._classPrefix1, 1058, 1819, 2051, 2980, 2291, 2663, 2282, 2190, 59, 60, 61, 85],
  ];
  static const List<int> _classPrefix0 = [1762, 1522, 2977, 2049, 2865, 2726, 2082, 2672, 2047, 997, 2744, 2464, 531, 532, 533, 2212, 530, 2597, 2529, 908, 866, 931, 876, 884, 897, 909, 900, 912, 877, 1782, 1590, 2708, 1004, 2648, 2808, 728, 716, 2204, 2281, 2189, 2125, 2129, 2133, 1579, 2875, 1576, 2850, 2136, 2122, 1233, 1246, 1221, 1222, 1223, 1224, 1225, 2382, 2381];
  static const List<int> _classPrefix1 = [1762, 1522, 2977, 2865, 2726, 2082, 2672, 2047, 997, 2744, 2464, 531, 532, 533, 2212, 530, 2597, 2529, 908, 866, 931, 876, 884, 897, 909, 900, 912, 877, 1590, 2708, 1004, 2808, 728, 716, 2204, 2125, 2129, 2133, 1579, 2875, 1576, 2850, 2136, 2122, 1233, 1246, 1221, 1222, 1223, 1224, 1225, 2382, 2381];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13], [0, 1, 2, 14, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13],
    [15, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13], [15, 1, 2, 14, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13],
    [16, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13], [16, 1, 2, 14, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13],
    [17, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13], [17, 1, 2, 14, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13],
  ];
}
