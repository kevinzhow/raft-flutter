// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `kbdButton`.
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

/// raft-ui recipe `kbdButton` (`dist/components/kbd-button/kbd-button.mjs`, index.mjs:33660).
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
    [2672, 2027, 2748, 2049, 1589, 809, 182, 2701, 2480, 1062, 2726, 2464, 770, 783, 2396, 2394, 2395, 1562, 1414, 1415, 1413, 1418, 1416, 1417, 1410, 1411, 1409, 1412, 1361, 1363, 1362],
    [2634, 2981, 1579, 2840, 2852],
    [1001, 1812, 2961, 2748, 959],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2],
  ];
}
