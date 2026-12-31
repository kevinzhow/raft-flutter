// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageReplies`.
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

/// raft-ui recipe `messageReplies` (`dist/components/message-replies/message-replies.recipe.mjs`, index.mjs:15370).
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
    [1755, 1522, 2314, 2977, 1527, 2865, 1546, 1550, 2350, 1588, 1004, 2638, 2653, 956, 2855, 1951, 742, 1555, 1562],
    [1522, 2748, 1531, 2049, 1589, 2849, 1572, 2855, 1875, 472, 471, 477, 475, 476, 481, 478, 470, 482, 469, 468, 483, 473, 474, 479, 480],
    [2027, 2049, 1587, 809, 504],
    [1522, 2314, 2049, 1589, 2849],
    [2314, 2747, 2927, 1580, 2855],
    [2314, 1523, 2927, 2852],
    [2332, 2748, 1577, 2868, 2809, 2852],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6],
  ];
}
