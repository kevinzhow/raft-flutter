// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `emptyState`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftEmptyStateRecipe].
class RaftEmptyStateRecipeStyle {
  const RaftEmptyStateRecipeStyle({
    required this.root, required this.content, required this.icon, required this.title,
    required this.description, required this.actions});
  final RaftSlotStyle root, content, icon, title, description, actions;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'content': content, 'icon': icon, 'title': title, 'description': description,
    'actions': actions};
}

/// raft-ui recipe `emptyState` (`dist/components/empty-state/empty-state.mjs`, index.mjs:20193).
///
/// Used by: EmptyState, EmptyStateActions, EmptyStateContent, EmptyStateDescription, EmptyStateIcon, EmptyStateTitle.
abstract final class RaftEmptyStateRecipe {
  static const String recipeName = 'emptyState';
  static const List<String> slotNames = ['root', 'content', 'icon', 'title', 'description', 'actions'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftEmptyStateRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftEmptyStateRecipeStyle(
      root: s[0], content: s[1], icon: s[2], title: s[3], description: s[4], actions: s[5]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1518, 2970, 2310, 1523, 2045, 2050, 2636, 2259, 2645, 2836],
    [1518, 2970, 2174, 2310, 1523, 2045, 1586, 2836, 109, 110],
    [2181, 2023, 2045, 2050, 499, 2845, 508],
    [2179, 2970, 2170, 2836, 2829, 1575, 2854, 1568, 2848],
    [2356, 2970, 2836, 2862, 332, 331, 335, 333, 334, 2152, 2833, 2845],
    [2349],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5],
  ];
}
