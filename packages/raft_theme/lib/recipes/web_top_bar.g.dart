// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `webTopBar`.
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

/// raft-ui recipe `webTopBar` (`dist/components/web-top-bar/web-top-bar.recipe.mjs`, index.mjs:33706).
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
    [1615, 1619, 2049, 1816, 2748, 1006, 1018, 975, 2856, 1581, 2726],
    [1522, 2049, 2058, 2512, 2608, 651],
    [1522, 2319, 2049, 2054],
    [1522, 2049, 2055, 2605, 2513, 295],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3],
  ];
}
