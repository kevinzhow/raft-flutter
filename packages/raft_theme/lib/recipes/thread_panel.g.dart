// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `threadPanel`.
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

/// raft-ui recipe `threadPanel` (`dist/components/thread-panel/thread-panel.recipe.mjs`, index.mjs:22319).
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
    [2047, 1522, 2789, 2292, 1527, 2672, 972, 1579, 2850, 1963, 1957],
    [1522, 1784, 2748, 2049, 1592, 2124, 2629, 293, 296, 1006, 1018, 972, 1964, 1958],
    [1522, 2292, 2314, 1523, 1527, 2672, 972],
    [2085, 2314, 1523, 2927, 1572, 1579, 2861, 2850],
    [1578, 2852],
    [1522, 2748, 2049, 1587, 2232, 571],
    [2672, 2991, 1522, 2748, 2049, 1589, 2653, 116, 115, 1006, 1017, 972, 2631],
    [2332, 1522, 2748, 2049, 1589],
    [2748, 2981, 1577, 2809, 2868, 2852],
    [2672, 2748, 1006, 1017, 997, 2508, 75],
    [2628, 2631],
    [2366, 1006, 2495, 2843, 1577, 1017, 2868, 2852],
    [2612, 2841, 2852, 1963, 1957],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12],
  ];
}
