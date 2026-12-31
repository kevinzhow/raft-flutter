// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `composerToolbarLabel`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftComposerToolbarLabelRecipe].
class RaftComposerToolbarLabelRecipeStyle {
  const RaftComposerToolbarLabelRecipeStyle({required this.root});
  final RaftSlotStyle root;
  Map<String, RaftSlotStyle> get slots => {'root': root};
}

/// raft-ui recipe `composerToolbarLabel` (`dist/components/composer/composer-toolbar-label.mjs`, index.mjs:18913).
///
/// Used by: ComposerToolbarLabel.
abstract final class RaftComposerToolbarLabelRecipe {
  static const String recipeName = 'composerToolbarLabel';
  static const List<String> slotNames = ['root'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftComposerToolbarLabelRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftComposerToolbarLabelRecipeStyle(root: s[0]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2027, 1062, 2726, 2049, 2301, 2243, 1590, 1579, 2840, 1580, 2850, 1913, 1914],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0],
  ];
}
