// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `radioGroup`.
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

/// raft-ui recipe `radioGroup` (`dist/components/radio-group/radio-group.mjs`, index.mjs:10589).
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
    [1532, 2797, 1508, 1212, 1213, 1214, 1498, 314],
    [2511, 1908, 2579, 2732, 1926, 1931, 2543, 2322, 1219, 729, 719, 721, 735, 2395, 689, 688, 2600, 953, 967, 923, 2679, 1481, 1218, 1216, 1225],
    [2418, 1442, 2620, 1926, 1931],
    [949, 2543, 903, 2594],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3],
  ];
}
