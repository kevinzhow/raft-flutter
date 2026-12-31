// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `radioGroup`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftRadioGroupRecipe].
class RaftRadioGroupRecipeStyle {
  const RaftRadioGroupRecipeStyle({
    required this.root, required this.item, required this.indicator, required this.dot});
  final RaftSlotStyle root, item, indicator, dot;
  Map<String, RaftSlotStyle> get slots => {'root': root, 'item': item, 'indicator': indicator, 'dot': dot};
}

/// raft-ui recipe `radioGroup` (`dist/components/radio-group/radio-group.mjs`, index.mjs:10835).
///
/// Used by: RadioGroup, RadioGroupIndicator, RadioGroupItem.
abstract final class RaftRadioGroupRecipe {
  static const String recipeName = 'radioGroup';
  static const List<String> slotNames = ['root', 'item', 'indicator', 'dot'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftRadioGroupRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftRadioGroupRecipeStyle(root: s[0], item: s[1], indicator: s[2], dot: s[3]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1615, 2977, 1590, 1278, 1279, 1280, 1579, 340],
    [2672, 2027, 2748, 2903, 2049, 2054, 2706, 2464, 1285, 770, 758, 761, 776, 2546, 725, 724, 2769, 1005, 1019, 973, 2850, 1562, 1284, 1282, 1292],
    [2573, 1522, 2789, 2049, 2054],
    [1001, 2706, 952, 2763],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3],
  ];
}
