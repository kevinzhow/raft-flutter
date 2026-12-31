// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `pickerTriggerButton`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftPickerTriggerButtonRecipe].
class RaftPickerTriggerButtonRecipeStyle {
  const RaftPickerTriggerButtonRecipeStyle({required this.base});
  final RaftSlotStyle base;
  Map<String, RaftSlotStyle> get slots => {'base': base};
}

/// raft-ui recipe `pickerTriggerButton` (`dist/components/picker-trigger-button/picker-trigger-button.mjs`, index.mjs:10264).
///
/// Used by: ComboboxTagFilter, PickerTriggerButton.
abstract final class RaftPickerTriggerButtonRecipe {
  static const String recipeName = 'pickerTriggerButton';
  static const List<String> slotNames = ['base'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftPickerTriggerButtonRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftPickerTriggerButtonRecipeStyle(base: s[0]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2672, 2027, 1824, 2748, 2049, 2054, 770, 786, 760, 2223, 2981, 2726, 2462, 2465, 2467, 1557, 1478, 1482, 1880, 1877, 499, 501, 70, 1589, 2703, 1004, 997, 2638, 2648, 1579, 2844, 1580, 2855, 2033, 2038, 1940, 739, 1339, 1347, 1344, 1342, 1343, 1336, 840, 1337, 1338, 1369, 1370, 1562, 1465, 1481, 1474, 1473, 486, 494, 77, 76, 1460, 1277, 413, 414, 415],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0],
  ];
}
