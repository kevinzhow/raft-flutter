// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `timecode`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftTimecodeRecipe].
class RaftTimecodeRecipeStyle {
  const RaftTimecodeRecipeStyle({
    required this.root, required this.current, required this.duration, required this.separator});
  final RaftSlotStyle root, current, duration, separator;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'current': current, 'duration': duration, 'separator': separator};
}

/// raft-ui recipe `timecode` (`dist/components/timecode/timecode.recipe.mjs`, index.mjs:35856).
///
/// Used by: Timecode, TimecodeCurrent, TimecodeDuration.
abstract final class RaftTimecodeRecipe {
  static const String recipeName = 'timecode';
  static const List<String> slotNames = ['root', 'current', 'duration', 'separator'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftTimecodeRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftTimecodeRecipeStyle(root: s[0], current: s[1], duration: s[2], separator: s[3]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2023, 2044, 2975, 1573, 2861, 2802],
    [],
    [2845],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 1],
  ];
}
