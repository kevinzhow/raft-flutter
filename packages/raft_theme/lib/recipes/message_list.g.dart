// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageList`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `tone` axis of `messageList` (default `faint`); `css` is the value as written in the raft-ui source.
enum RaftMessageListRecipeTone {
  faint('faint'), muted('muted');
  const RaftMessageListRecipeTone(this.css); final String css;
}

/// Resolved slots of [RaftMessageListRecipe].
class RaftMessageListRecipeStyle {
  const RaftMessageListRecipeStyle({
    required this.root, required this.viewport, required this.content, required this.dateDividerRoot,
    required this.dateDividerRule, required this.dateDividerChip, required this.endFade, required this.notice,
    required this.historyLimited});
  final RaftSlotStyle
    root, viewport, content, dateDividerRoot, dateDividerRule, dateDividerChip, endFade, notice,
    historyLimited;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'viewport': viewport, 'content': content, 'dateDividerRoot': dateDividerRoot,
    'dateDividerRule': dateDividerRule, 'dateDividerChip': dateDividerChip, 'endFade': endFade,
    'notice': notice, 'historyLimited': historyLimited};
}

/// raft-ui recipe `messageList` (`dist/components/message-list/message-list.recipe.mjs`, index.mjs:16915).
///
/// Used by: MessageList, MessageListDateDivider, MessageListEndFade, MessageListHistoryLimited, MessageListNotice.
abstract final class RaftMessageListRecipe {
  static const String recipeName = 'messageList';
  static const List<String> slotNames = [
    'root', 'viewport', 'content', 'dateDividerRoot', 'dateDividerRule', 'dateDividerChip', 'endFade',
    'notice', 'historyLimited'
  ];
  static const List<RaftRecipeAxis> axes = [RaftRecipeAxis('tone', ['faint', 'muted'], 'faint', false)];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftMessageListRecipeStyle resolve({
    RaftMessageListRecipeTone? tone, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([tone?.css], states, tokens);
    return RaftMessageListRecipeStyle(
      root: s[0], viewport: s[1], content: s[2], dateDividerRoot: s[3], dateDividerRule: s[4],
      dateDividerChip: s[5], endFade: s[6], notice: s[7], historyLimited: s[8]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2665, 1822, 2288],
    [2782, 2288, 2310, 2474],
    [1518, 2304, 2970, 2310, 1523],
    [1518, 2719, 2045, 1586, 2634, 2617, 2501],
    [1519, 2311, 1020, 1013],
    [2023, 2045, 1573, 2861, 2974, 2845],
    [2569, 729, 2037, 1025, 2993, 1825, 978, 1579, 2884],
    [2836, 2620, 2505, 1573, 2861, 2845],
    [2023, 2045, 1817, 1584, 2687, 2629, 1573, 2861, 2848, 2029, 2033, 501],
    [2836, 2620, 2505, 1573, 2861, 2848],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8], [0, 1, 2, 3, 4, 5, 6, 9, 8],
  ];
}
