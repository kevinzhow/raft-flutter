// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `activityInboxSidebar`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftActivityInboxSidebarRecipe].
class RaftActivityInboxSidebarRecipeStyle {
  const RaftActivityInboxSidebarRecipeStyle({
    required this.sidebar, required this.sidebarBody, required this.sidebarContent});
  final RaftSlotStyle sidebar, sidebarBody, sidebarContent;
  Map<String, RaftSlotStyle> get slots => {
    'sidebar': sidebar, 'sidebarBody': sidebarBody, 'sidebarContent': sidebarContent};
}

/// raft-ui recipe `activityInboxSidebar` (`dist/components/activity-inbox/activity-inbox-sidebar.recipe.mjs`, index.mjs:25885).
///
/// Used by: ActivityInboxSidebar.
abstract final class RaftActivityInboxSidebarRecipe {
  static const String recipeName = 'activityInboxSidebar';
  static const List<String> slotNames = ['sidebar', 'sidebarBody', 'sidebarContent'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftActivityInboxSidebarRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftActivityInboxSidebarRecipeStyle(sidebar: s[0], sidebarBody: s[1], sidebarContent: s[2]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2741, 2122, 2188, 2946, 1016, 1014, 968],
    [968],
    [2641, 432, 431, 53, 55, 430, 433, 434, 2206, 54, 57, 429, 58, 56, 435, 69],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2],
  ];
}
