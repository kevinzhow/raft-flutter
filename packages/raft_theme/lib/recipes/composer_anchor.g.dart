// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `composerAnchor`.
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

/// raft-ui recipe `composerAnchor` (`dist/components/composer/composer-anchor.mjs`, index.mjs:32596).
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
    [2023, 1801, 2170, 2310, 2045, 1584, 2727, 2353, 2694, 2577, 2514, 1573, 2861, 2974, 2802, 965, 2855, 484, 499],
    [1611, 2762, 2741, 2528, 2694, 2460, 2855, 1936, 736, 1558, 766, 741, 772, 2665, 2537, 483],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1],
  ];
}
