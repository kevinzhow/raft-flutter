// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `taskCard`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftTaskCardRecipe].
class RaftTaskCardRecipeStyle {
  const RaftTaskCardRecipeStyle({
    required this.root, required this.row, required this.body, required this.meta, required this.channel,
    required this.number, required this.legacy, required this.title, required this.description});
  final RaftSlotStyle root, row, body, meta, channel, number, legacy, title, description;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'row': row, 'body': body, 'meta': meta, 'channel': channel, 'number': number,
    'legacy': legacy, 'title': title, 'description': description};
}

/// raft-ui recipe `taskCard` (`dist/components/task-card/task-card.recipe.mjs`, index.mjs:22880).
///
/// Used by: TaskCard, TaskCardBody, TaskCardChannel, TaskCardLegacy, TaskCardMeta, TaskCardNumber, TaskCardRow, TaskCardSubtitle, TaskCardTitle.
abstract final class RaftTaskCardRecipe {
  static const String recipeName = 'taskCard';
  static const List<String> slotNames = [
    'root', 'row', 'body', 'meta', 'channel', 'number', 'legacy', 'title', 'description'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftTaskCardRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftTaskCardRecipeStyle(
      root: s[0], row: s[1], body: s[2], meta: s[3], channel: s[4], number: s[5], legacy: s[6], title: s[7],
      description: s[8]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2665, 2970, 2858, 1099, 1075, 1078, 1633, 2333, 2334, 2695, 999, 1013, 969, 2479, 2843, 2737, 1101, 1098, 1071, 1074, 1632],
    [1518, 2310, 2047, 1586],
    [2310, 1519],
    [1518, 2310, 1525, 2045, 1586, 2179],
    [2310, 2920, 1573, 2861, 1574, 2845],
    [2741, 1573, 2861, 1574, 2845],
    [2741, 2023, 1817, 2045, 2687, 2629, 2641, 2029, 2033, 1573, 2861, 1574, 2848],
    [2076, 2980, 2831, 1576, 2843, 1955],
    [2075, 2980, 2344, 2833, 2848, 1955],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8],
  ];
}
