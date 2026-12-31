// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `toggleGroup`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftToggleGroupRecipe].
class RaftToggleGroupRecipeStyle {
  const RaftToggleGroupRecipeStyle({required this.root, required this.item, required this.label});
  final RaftSlotStyle root, item, label;
  Map<String, RaftSlotStyle> get slots => {'root': root, 'item': item, 'label': label};
}

/// raft-ui recipe `toggleGroup` (`dist/components/toggle-group/toggle-group.mjs`, index.mjs:12580).
///
/// Used by: ToggleGroup, ToggleGroupItem, ToggleGroupLabel.
abstract final class RaftToggleGroupRecipe {
  static const String recipeName = 'toggleGroup';
  static const List<String> slotNames = ['root', 'item', 'label'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftToggleGroupRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftToggleGroupRecipeStyle(root: s[0], item: s[1], label: s[2]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2027, 2174, 2049, 1118, 1119, 1124, 1125, 1596, 2695, 956, 2487],
    [2027, 1824, 2314, 2748, 2049, 2054, 1589, 2981, 2461, 2465, 2467, 1478, 1285, 499, 501, 2703, 1005, 1027, 997, 2639, 1579, 2840, 1580, 2855, 487, 1940, 739, 2726, 1402, 1401, 1403, 1407, 1405, 1406, 1404, 1398, 1399, 1562, 1289, 1292, 1288],
    [2927],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2],
  ];
}
