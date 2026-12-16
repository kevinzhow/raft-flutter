// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `toggleGroup`.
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
    [2023, 2170, 2045, 1114, 1115, 1120, 1121, 1592, 2688, 952, 2483],
    [2023, 1820, 2310, 2741, 2045, 2050, 1585, 2974, 2457, 2461, 2463, 1474, 1281, 497, 499, 2696, 1001, 1023, 993, 2632, 1575, 2833, 1576, 2848, 485, 1936, 735, 2719, 1398, 1397, 1399, 1403, 1401, 1402, 1400, 1394, 1395, 1558, 1285, 1288, 1284],
    [2920],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2],
  ];
}
