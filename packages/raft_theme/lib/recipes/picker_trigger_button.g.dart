// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `pickerTriggerButton`.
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
    [2665, 2023, 1820, 2741, 2045, 2050, 766, 782, 756, 2219, 2974, 2719, 2458, 2461, 2463, 1553, 1474, 1478, 1876, 1873, 497, 499, 70, 1585, 2696, 1000, 993, 2631, 2641, 1575, 2837, 1576, 2848, 2029, 2034, 1936, 735, 1335, 1343, 1340, 1338, 1339, 1332, 836, 1333, 1334, 1365, 1366, 1558, 1461, 1477, 1470, 1469, 484, 492, 77, 76, 1456, 1273, 411, 412, 413],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0],
  ];
}
