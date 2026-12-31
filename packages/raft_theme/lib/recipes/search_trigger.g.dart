// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `searchTrigger`.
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

/// raft-ui recipe `searchTrigger` (`dist/components/search/search-trigger.mjs`, index.mjs:27288).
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
    [2672, 2027, 1778, 2971, 2174, 2314, 2748, 2049, 1590, 2639, 2703, 1005, 1016, 973, 2865, 1579, 2838, 1578, 2852, 2726, 2464, 742, 1562, 1471, 1468, 1465, 1466, 1481, 824, 823, 821, 822, 837, 499, 501, 357],
    [2314, 1523, 2927],
    [2332, 2748],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2],
  ];
}
