// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `sidebarMenuRecipe`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftSidebarMenuRecipe].
class RaftSidebarMenuRecipeStyle {
  const RaftSidebarMenuRecipeStyle({
    required this.sidebarMenu, required this.sidebarMenuIcon, required this.sidebarMenuTitle,
    required this.sidebarMenuAside, required this.sidebarMenuCount});
  final RaftSlotStyle sidebarMenu, sidebarMenuIcon, sidebarMenuTitle, sidebarMenuAside, sidebarMenuCount;
  Map<String, RaftSlotStyle> get slots => {
    'sidebarMenu': sidebarMenu, 'sidebarMenuIcon': sidebarMenuIcon, 'sidebarMenuTitle': sidebarMenuTitle,
    'sidebarMenuAside': sidebarMenuAside, 'sidebarMenuCount': sidebarMenuCount};
}

/// raft-ui recipe `sidebarMenuRecipe` (`dist/components/sidebar/sidebar-menu.recipe.mjs`, index.mjs:5915).
///
/// Used by: SidebarMenu, SidebarMenuAside, SidebarMenuCount, SidebarMenuIcon, SidebarMenuTitle.
abstract final class RaftSidebarMenuRecipe {
  static const String recipeName = 'sidebarMenuRecipe';
  static const List<String> slotNames = [
    'sidebarMenu', 'sidebarMenuIcon', 'sidebarMenuTitle', 'sidebarMenuAside', 'sidebarMenuCount'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftSidebarMenuRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftSidebarMenuRecipeStyle(
      sidebarMenu: s[0], sidebarMenuIcon: s[1], sidebarMenuTitle: s[2], sidebarMenuAside: s[3],
      sidebarMenuCount: s[4]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1522, 2314, 1523, 2049, 1819, 1589, 2711, 1579, 2849, 1572, 2369, 2907, 2852, 1953, 813, 2464, 1562],
    [1522, 2748, 2049, 2054, 501, 497, 522, 2766, 504, 517, 523],
    [2314, 2927],
    [1522, 2748, 2049, 1588],
    [1577, 2868, 1578, 2809, 2852],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4],
  ];
}
