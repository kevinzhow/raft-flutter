// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `sidebarSectionRecipe`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftSidebarSectionRecipe].
class RaftSidebarSectionRecipeStyle {
  const RaftSidebarSectionRecipeStyle({
    required this.sidebarSection, required this.sidebarList, required this.sidebarSectionEmpty,
    required this.sidebarSectionHeader, required this.sidebarSectionDisclosure,
    required this.sidebarSectionChevronSlot, required this.sidebarSectionEndChevron,
    required this.sidebarSectionTitle, required this.sidebarSectionCount,
    required this.sidebarSectionAttention, required this.sidebarSectionTrailing,
    required this.sidebarSectionControls, required this.sidebarSectionControl});
  final RaftSlotStyle
    sidebarSection, sidebarList, sidebarSectionEmpty, sidebarSectionHeader, sidebarSectionDisclosure,
    sidebarSectionChevronSlot, sidebarSectionEndChevron, sidebarSectionTitle, sidebarSectionCount,
    sidebarSectionAttention, sidebarSectionTrailing, sidebarSectionControls, sidebarSectionControl;
  Map<String, RaftSlotStyle> get slots => {
    'sidebarSection': sidebarSection, 'sidebarList': sidebarList, 'sidebarSectionEmpty': sidebarSectionEmpty,
    'sidebarSectionHeader': sidebarSectionHeader, 'sidebarSectionDisclosure': sidebarSectionDisclosure,
    'sidebarSectionChevronSlot': sidebarSectionChevronSlot,
    'sidebarSectionEndChevron': sidebarSectionEndChevron, 'sidebarSectionTitle': sidebarSectionTitle,
    'sidebarSectionCount': sidebarSectionCount, 'sidebarSectionAttention': sidebarSectionAttention,
    'sidebarSectionTrailing': sidebarSectionTrailing, 'sidebarSectionControls': sidebarSectionControls,
    'sidebarSectionControl': sidebarSectionControl};
}

/// raft-ui recipe `sidebarSectionRecipe` (`dist/components/sidebar/sidebar-section.recipe.mjs`, index.mjs:5692).
///
/// Used by: SidebarList, SidebarSection, SidebarSectionAttention, SidebarSectionChevron, SidebarSectionControl, SidebarSectionControls, SidebarSectionCount, SidebarSectionDisclosure, SidebarSectionEmpty, SidebarSectionEndChevron, SidebarSectionHeader, SidebarSectionTitle, SidebarSectionTrailing.
abstract final class RaftSidebarSectionRecipe {
  static const String recipeName = 'sidebarSectionRecipe';
  static const List<String> slotNames = [
    'sidebarSection', 'sidebarList', 'sidebarSectionEmpty', 'sidebarSectionHeader',
    'sidebarSectionDisclosure', 'sidebarSectionChevronSlot', 'sidebarSectionEndChevron',
    'sidebarSectionTitle', 'sidebarSectionCount', 'sidebarSectionAttention', 'sidebarSectionTrailing',
    'sidebarSectionControls', 'sidebarSectionControl'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftSidebarSectionRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftSidebarSectionRecipeStyle(
      sidebarSection: s[0], sidebarList: s[1], sidebarSectionEmpty: s[2], sidebarSectionHeader: s[3],
      sidebarSectionDisclosure: s[4], sidebarSectionChevronSlot: s[5], sidebarSectionEndChevron: s[6],
      sidebarSectionTitle: s[7], sidebarSectionCount: s[8], sidebarSectionAttention: s[9],
      sidebarSectionTrailing: s[10], sidebarSectionControls: s[11], sidebarSectionControl: s[12]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1756, 2626],
    [1518, 1523, 1583, 2646, 2256],
    [2624, 2251, 2646, 1575, 2842, 2845],
    [1518, 2045, 2049, 1757, 2357, 1815, 1586, 2611, 2488, 2520, 2589, 2240, 2258, 2250, 2255, 2418],
    [1518, 2310, 1519, 2045, 64, 403, 1815, 1585, 2704, 1000, 1575, 2842, 1568, 2365, 2900, 2845, 2460, 1558, 62, 63],
    [1518, 2761, 2741, 2045, 2050, 2232],
    [1925, 2227, 518, 1377],
    [2310, 2920],
    [1573, 2861, 1574, 2802, 2845],
    [2023, 2314, 2741, 2045, 2050, 1700],
    [2665, 1518, 2314, 2741, 2045, 2051],
    [1518, 2741, 2045, 1584, 295],
    [2665, 1518, 1801, 2967, 2318, 2741, 2045, 2050, 2475, 195, 2269, 2230, 2241, 499, 484, 568, 2845, 1949, 740, 1560, 1386, 1393, 2413, 2415, 2414, 2570, 2572, 2571, 2416, 2417],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12],
  ];
}
