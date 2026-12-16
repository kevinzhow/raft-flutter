// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `dialogNav`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftDialogNavRecipe].
class RaftDialogNavRecipeStyle {
  const RaftDialogNavRecipeStyle({required this.root, required this.content});
  final RaftSlotStyle root, content;
  Map<String, RaftSlotStyle> get slots => {'root': root, 'content': content};
}

/// raft-ui recipe `dialogNav` (`dist/components/dialog/dialog.mjs`, index.mjs:2969).
///
/// Used by: DialogNav.
abstract final class RaftDialogNavRecipe {
  static const String recipeName = 'dialogNav';
  static const List<String> slotNames = ['root', 'content'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftDialogNavRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftDialogNavRecipeStyle(root: s[0], content: s[1]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2741, 2945, 1016, 1014, 2646, 2122],
    [1518, 1523, 1583],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1],
  ];
}
