// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `searchTrigger`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftSearchTriggerRecipe].
class RaftSearchTriggerRecipeStyle {
  const RaftSearchTriggerRecipeStyle({required this.root, required this.label, required this.shortcut});
  final RaftSlotStyle root, label, shortcut;
  Map<String, RaftSlotStyle> get slots => {'root': root, 'label': label, 'shortcut': shortcut};
}

/// raft-ui recipe `searchTrigger` (`dist/components/search/search-trigger.mjs`, index.mjs:27283).
///
/// Used by: SearchTrigger, SearchTriggerLabel, SearchTriggerShortcut.
abstract final class RaftSearchTriggerRecipe {
  static const String recipeName = 'searchTrigger';
  static const List<String> slotNames = ['root', 'label', 'shortcut'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftSearchTriggerRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftSearchTriggerRecipeStyle(root: s[0], label: s[1], shortcut: s[2]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2665, 2023, 1774, 2964, 2170, 2310, 2741, 2045, 1586, 2632, 2696, 1001, 1012, 969, 2858, 1575, 2831, 1574, 2845, 2719, 2460, 738, 1558, 1467, 1464, 1461, 1462, 1477, 820, 819, 817, 818, 833, 497, 499, 355],
    [2310, 1519, 2920],
    [2328, 2741],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2],
  ];
}
