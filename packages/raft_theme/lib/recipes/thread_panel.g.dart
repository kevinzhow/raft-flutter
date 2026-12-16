// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `threadPanel`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftThreadPanelRecipe].
class RaftThreadPanelRecipeStyle {
  const RaftThreadPanelRecipeStyle({
    required this.root, required this.header, required this.content, required this.title,
    required this.titleMeta, required this.actions, required this.search, required this.searchTrailing,
    required this.searchCount, required this.originalMessage, required this.replySummary,
    required this.replyCount, required this.footer});
  final RaftSlotStyle
    root, header, content, title, titleMeta, actions, search, searchTrailing, searchCount, originalMessage,
    replySummary, replyCount, footer;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'header': header, 'content': content, 'title': title, 'titleMeta': titleMeta,
    'actions': actions, 'search': search, 'searchTrailing': searchTrailing, 'searchCount': searchCount,
    'originalMessage': originalMessage, 'replySummary': replySummary, 'replyCount': replyCount,
    'footer': footer};
}

/// raft-ui recipe `threadPanel` (`dist/components/thread-panel/thread-panel.recipe.mjs`, index.mjs:22314).
///
/// Used by: ThreadPanelActions, ThreadPanelContent, ThreadPanelFooter, ThreadPanelHeader, ThreadPanelOriginalMessage, ThreadPanelReplyCount, ThreadPanelReplySummary, ThreadPanelRoot, ThreadPanelSearch, ThreadPanelSearchCount, ThreadPanelSearchTrailing, ThreadPanelTitle, ThreadPanelTitleMeta.
abstract final class RaftThreadPanelRecipe {
  static const String recipeName = 'threadPanel';
  static const List<String> slotNames = [
    'root', 'header', 'content', 'title', 'titleMeta', 'actions', 'search', 'searchTrailing', 'searchCount',
    'originalMessage', 'replySummary', 'replyCount', 'footer'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftThreadPanelRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftThreadPanelRecipeStyle(
      root: s[0], header: s[1], content: s[2], title: s[3], titleMeta: s[4], actions: s[5], search: s[6],
      searchTrailing: s[7], searchCount: s[8], originalMessage: s[9], replySummary: s[10], replyCount: s[11],
      footer: s[12]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2043, 1518, 2782, 2288, 1523, 2665, 968, 1575, 2843, 1959, 1953],
    [1518, 1780, 2741, 2045, 1588, 2120, 2622, 292, 295, 1002, 1014, 968, 1960, 1954],
    [1518, 2288, 2310, 1519, 1523, 2665, 968],
    [2081, 2310, 1519, 2920, 1568, 1575, 2854, 2843],
    [1574, 2845],
    [1518, 2741, 2045, 1583, 2228, 569],
    [2665, 2984, 1518, 2741, 2045, 1585, 2646, 115, 114, 1002, 1013, 968, 2624],
    [2328, 1518, 2741, 2045, 1585],
    [2741, 2974, 1573, 2802, 2861, 2845],
    [2665, 2741, 1002, 1013, 993, 2504, 75],
    [2621, 2624],
    [2362, 1002, 2491, 2836, 1573, 1013, 2861, 2845],
    [2605, 2834, 2845, 1959, 1953],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12],
  ];
}
