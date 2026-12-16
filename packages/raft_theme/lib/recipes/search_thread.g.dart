// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `searchThread`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftSearchThreadRecipe].
class RaftSearchThreadRecipeStyle {
  const RaftSearchThreadRecipeStyle({
    required this.thread, required this.threadHeader, required this.threadMeta, required this.threadTimestamp,
    required this.threadTitle, required this.threadMessages});
  final RaftSlotStyle thread, threadHeader, threadMeta, threadTimestamp, threadTitle, threadMessages;
  Map<String, RaftSlotStyle> get slots => {
    'thread': thread, 'threadHeader': threadHeader, 'threadMeta': threadMeta,
    'threadTimestamp': threadTimestamp, 'threadTitle': threadTitle, 'threadMessages': threadMessages};
}

/// raft-ui recipe `searchThread` (`dist/components/search/search-thread.recipe.mjs`, index.mjs:27189).
///
/// Used by: SearchThreadResult, SearchThreadResultHeader, SearchThreadResultMessages, SearchThreadResultMeta, SearchThreadResultTimestamp, SearchThreadResultTitle.
abstract final class RaftSearchThreadRecipe {
  static const String recipeName = 'searchThread';
  static const List<String> slotNames = [
    'thread', 'threadHeader', 'threadMeta', 'threadTimestamp', 'threadTitle', 'threadMessages'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftSearchThreadRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftSearchThreadRecipeStyle(
      thread: s[0], threadHeader: s[1], threadMeta: s[2], threadTimestamp: s[3], threadTitle: s[4],
      threadMessages: s[5]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2465, 2665, 2701, 1000, 993, 2843, 2737],
    [2646, 2624, 2610, 2488],
    [1518, 1527, 2045, 2177, 1585, 1573, 2861, 1574, 2845],
    [2365, 2328],
    [1575, 2833, 1576, 2843],
    [1518, 1523, 1583, 2646, 1022, 993],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5],
  ];
}
