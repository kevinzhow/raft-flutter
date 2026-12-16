// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `webTopBar`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftWebTopBarRecipe].
class RaftWebTopBarRecipeStyle {
  const RaftWebTopBarRecipeStyle({
    required this.root, required this.start, required this.center, required this.end});
  final RaftSlotStyle root, start, center, end;
  Map<String, RaftSlotStyle> get slots => {'root': root, 'start': start, 'center': center, 'end': end};
}

/// raft-ui recipe `webTopBar` (`dist/components/web-top-bar/web-top-bar.recipe.mjs`, index.mjs:33701).
///
/// Used by: WebTopBarCenter, WebTopBarEnd, WebTopBarRoot, WebTopBarStart.
abstract final class RaftWebTopBarRecipe {
  static const String recipeName = 'webTopBar';
  static const List<String> slotNames = ['root', 'start', 'center', 'end'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftWebTopBarRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftWebTopBarRecipeStyle(root: s[0], start: s[1], center: s[2], end: s[3]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1611, 1615, 2045, 1812, 2741, 1002, 1014, 971, 2849, 1577, 2719],
    [1518, 2045, 2054, 2508, 2601, 649],
    [1518, 2315, 2045, 2050],
    [1518, 2045, 2051, 2598, 2509, 294],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3],
  ];
}
