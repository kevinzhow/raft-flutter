// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageList`.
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

/// raft-ui recipe `messageList` (`dist/components/message-list/message-list.recipe.mjs`, index.mjs:16920).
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
    [2672, 1826, 2292],
    [2789, 2292, 2314, 2478],
    [1522, 2308, 2977, 2314, 1527],
    [1522, 2726, 2049, 1590, 2641, 2624, 2505],
    [1523, 2315, 1024, 1017],
    [2027, 2049, 1577, 2868, 2981, 2852],
    [2573, 733, 2041, 1029, 3000, 1829, 982, 1583, 2891],
    [2843, 2627, 2509, 1577, 2868, 2852],
    [2027, 2049, 1821, 1588, 2694, 2636, 1577, 2868, 2855, 2033, 2037, 503],
    [2843, 2627, 2509, 1577, 2868, 2855],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8], [0, 1, 2, 3, 4, 5, 6, 9, 8],
  ];
}
