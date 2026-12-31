// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `emptyState`.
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

/// raft-ui recipe `emptyState` (`dist/components/empty-state/empty-state.mjs`, index.mjs:20198).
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
    [1522, 2977, 2314, 1527, 2049, 2054, 2643, 2263, 2652, 2843],
    [1522, 2977, 2178, 2314, 1527, 2049, 1590, 2843, 110, 111],
    [2185, 2027, 2049, 2054, 501, 2852, 510],
    [2183, 2977, 2174, 2843, 2836, 1579, 2861, 1572, 2855],
    [2360, 2977, 2843, 2869, 334, 333, 337, 335, 336, 2156, 2840, 2852],
    [2353],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5],
  ];
}
