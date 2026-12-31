// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `composerAnchor`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftComposerAnchorRecipe].
class RaftComposerAnchorRecipeStyle {
  const RaftComposerAnchorRecipeStyle({required this.root, required this.remove});
  final RaftSlotStyle root, remove;
  Map<String, RaftSlotStyle> get slots => {'root': root, 'remove': remove};
}

/// raft-ui recipe `composerAnchor` (`dist/components/composer/composer-anchor.mjs`, index.mjs:32601).
///
/// Used by: ComposerAnchor, ComposerAnchorRemove.
abstract final class RaftComposerAnchorRecipe {
  static const String recipeName = 'composerAnchor';
  static const List<String> slotNames = ['root', 'remove'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftComposerAnchorRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftComposerAnchorRecipeStyle(root: s[0], remove: s[1]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2027, 1805, 2174, 2314, 2049, 1588, 2734, 2357, 2701, 2584, 2518, 1577, 2868, 2981, 2809, 969, 2862, 486, 501],
    [1615, 2769, 2748, 2532, 2701, 2464, 2862, 1940, 740, 1562, 770, 745, 776, 2672, 2541, 485],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1],
  ];
}
