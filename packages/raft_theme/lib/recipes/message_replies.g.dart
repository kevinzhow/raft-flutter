// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageReplies`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftMessageRepliesRecipe].
class RaftMessageRepliesRecipeStyle {
  const RaftMessageRepliesRecipeStyle({
    required this.root, required this.summary, required this.summaryItem, required this.reply,
    required this.sender, required this.content, required this.time});
  final RaftSlotStyle root, summary, summaryItem, reply, sender, content, time;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'summary': summary, 'summaryItem': summaryItem, 'reply': reply, 'sender': sender,
    'content': content, 'time': time};
}

/// raft-ui recipe `messageReplies` (`dist/components/message-replies/message-replies.recipe.mjs`, index.mjs:14968).
///
/// Used by: MessageReplies, MessageRepliesItem, MessageRepliesItemContent, MessageRepliesItemSender, MessageRepliesItemTime, MessageRepliesSummary, MessageRepliesSummaryItem.
abstract final class RaftMessageRepliesRecipe {
  static const String recipeName = 'messageReplies';
  static const List<String> slotNames = [
    'root', 'summary', 'summaryItem', 'reply', 'sender', 'content', 'time'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftMessageRepliesRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftMessageRepliesRecipeStyle(
      root: s[0], summary: s[1], summaryItem: s[2], reply: s[3], sender: s[4], content: s[5], time: s[6]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1664, 1442, 2188, 2797, 1446, 2694, 1465, 1469, 2219, 1506, 952, 2478, 2493, 907, 2684, 1852, 704, 1474, 1481],
    [1442, 2579, 1450, 1926, 1507, 2678, 1491, 2684, 1779, 444, 443, 449, 447, 448, 453, 450, 442, 454, 441, 440, 455, 445, 446, 451, 452],
    [1908, 1926, 1505, 768, 476],
    [1442, 2188, 1926, 1507, 2678],
    [2188, 2578, 2754, 1499, 2684],
    [2188, 1443, 2754, 2681],
    [2205, 2579, 1496, 2697, 2639, 2681],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6],
  ];
}
