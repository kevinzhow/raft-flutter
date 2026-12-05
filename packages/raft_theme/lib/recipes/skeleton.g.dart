// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `skeleton`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `variant` axis of `skeleton` (default `block`); `css` is the value as written in the raft-ui source.
enum RaftSkeletonRecipeVariant {
  line('line'), block('block'), circle('circle');
  const RaftSkeletonRecipeVariant(this.css); final String css;
}

/// Resolved slots of [RaftSkeletonRecipe].
class RaftSkeletonRecipeStyle {
  const RaftSkeletonRecipeStyle({required this.root});
  final RaftSlotStyle root;
  Map<String, RaftSlotStyle> get slots => {'root': root};
}

/// raft-ui recipe `skeleton` (`dist/components/skeleton/skeleton.mjs`, index.mjs:19545).
///
/// Used by: Skeleton.
abstract final class RaftSkeletonRecipe {
  static const String recipeName = 'skeleton';
  static const List<String> slotNames = ['root'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('variant', ['line', 'block', 'circle'], 'block', false)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftSkeletonRecipeStyle resolve({
    RaftSkeletonRecipeVariant? variant, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([variant?.css], states, tokens);
    return RaftSkeletonRecipeStyle(root: s[0]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [771, 2208, 2418, 1149, 1148, 1147, 1146, 1704],
    [771, 2208, 2418, 1149, 1148, 1147, 1146],
    [771, 2208, 2418, 1149, 1148, 1147, 1146, 2548, 907],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0], [1], [2],
  ];
}
