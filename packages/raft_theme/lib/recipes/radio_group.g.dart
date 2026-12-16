// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `radioGroup`.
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
    [1611, 2970, 1586, 1274, 1275, 1276, 1575, 338],
    [2665, 2023, 2741, 2896, 2045, 2050, 2699, 2460, 1281, 766, 754, 757, 772, 2542, 721, 720, 2762, 1001, 1015, 969, 2843, 1558, 1280, 1278, 1288],
    [2569, 1518, 2782, 2045, 2050],
    [997, 2699, 948, 2756],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3],
  ];
}
