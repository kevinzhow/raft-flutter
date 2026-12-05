// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `kbdButton`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftKbdButtonRecipe].
class RaftKbdButtonRecipeStyle {
  const RaftKbdButtonRecipeStyle({required this.root, required this.placeholder, required this.caret});
  final RaftSlotStyle root, placeholder, caret;
  Map<String, RaftSlotStyle> get slots => {'root': root, 'placeholder': placeholder, 'caret': caret};
}

/// raft-ui recipe `kbdButton` (`dist/components/kbd-button/kbd-button.mjs`, index.mjs:31362).
///
/// Used by: KbdButton, KbdButtonCaret, KbdButtonPlaceholder.
abstract final class RaftKbdButtonRecipe {
  static const String recipeName = 'kbdButton';
  static const List<String> slotNames = ['root', 'placeholder', 'caret'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftKbdButtonRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftKbdButtonRecipeStyle(root: s[0], placeholder: s[1], caret: s[2]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2511, 1908, 2579, 1926, 1507, 768, 168, 2538, 2336, 1008, 2563, 2322, 729, 742, 2262, 2260, 2261, 1481, 1341, 1342, 1340, 1345, 1343, 1344, 1337, 1338, 1336, 1339, 1288, 1290, 1289],
    [2474, 2801, 1498, 2669, 2681],
    [949, 1717, 2783, 2579, 909],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2],
  ];
}
