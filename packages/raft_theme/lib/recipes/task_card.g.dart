// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `taskCard`.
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

/// raft-ui recipe `taskCard` (`dist/components/task-card/task-card.recipe.mjs`, index.mjs:22885).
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
    [2672, 2977, 2865, 1103, 1079, 1082, 1637, 2337, 2338, 2702, 1003, 1017, 973, 2483, 2850, 2744, 1105, 1102, 1075, 1078, 1636],
    [1522, 2314, 2051, 1590],
    [2314, 1523],
    [1522, 2314, 1529, 2049, 1590, 2183],
    [2314, 2927, 1577, 2868, 1578, 2852],
    [2748, 1577, 2868, 1578, 2852],
    [2748, 2027, 1821, 2049, 2694, 2636, 2648, 2033, 2037, 1577, 2868, 1578, 2855],
    [2080, 2987, 2838, 1580, 2850, 1959],
    [2079, 2987, 2348, 2840, 2855, 1959],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8],
  ];
}
