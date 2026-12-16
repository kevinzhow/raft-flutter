// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageReplies`.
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

/// raft-ui recipe `messageReplies` (`dist/components/message-replies/message-replies.recipe.mjs`, index.mjs:15365).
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
    [1751, 1518, 2310, 2970, 1523, 2858, 1542, 1546, 2346, 1584, 1000, 2631, 2646, 952, 2848, 1947, 738, 1551, 1558],
    [1518, 2741, 1527, 2045, 1585, 2842, 1568, 2848, 1871, 470, 469, 475, 473, 474, 479, 476, 468, 480, 467, 466, 481, 471, 472, 477, 478],
    [2023, 2045, 1583, 805, 502],
    [1518, 2310, 2045, 1585, 2842],
    [2310, 2740, 2920, 1576, 2848],
    [2310, 1519, 2920, 2845],
    [2328, 2741, 1573, 2861, 2802, 2845],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6],
  ];
}
