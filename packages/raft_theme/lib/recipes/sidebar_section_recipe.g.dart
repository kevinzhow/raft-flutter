// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `sidebarSectionRecipe`.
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
    [1760, 2633],
    [1522, 1527, 1587, 2653, 2260],
    [2631, 2255, 2653, 1579, 2849, 2852],
    [1522, 2049, 2053, 1761, 2361, 1819, 1590, 2618, 2492, 2524, 2596, 2244, 2262, 2254, 2259, 2422],
    [1522, 2314, 1523, 2049, 64, 405, 1819, 1589, 2711, 1004, 1579, 2849, 1572, 2369, 2907, 2852, 2464, 1562, 62, 63],
    [1522, 2768, 2748, 2049, 2054, 2236],
    [1929, 2231, 520, 1381],
    [2314, 2927],
    [1577, 2868, 1578, 2809, 2852],
    [2027, 2318, 2748, 2049, 2054, 1704],
    [2672, 1522, 2318, 2748, 2049, 2055],
    [1522, 2748, 2049, 1588, 296],
    [2672, 1522, 1805, 2974, 2322, 2748, 2049, 2054, 2479, 196, 2273, 2234, 2245, 501, 486, 570, 2852, 1953, 744, 1564, 1390, 1397, 2417, 2419, 2418, 2575, 2577, 2576, 2420, 2421],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12],
  ];
}
