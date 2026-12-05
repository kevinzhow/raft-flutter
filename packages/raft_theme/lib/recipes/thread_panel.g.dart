// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `threadPanel`.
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

/// raft-ui recipe `threadPanel` (`dist/components/thread-panel/thread-panel.recipe.mjs`, index.mjs:21907).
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
    [1924, 1442, 2620, 2166, 1446, 2511, 922, 1498, 2679, 1861, 1858],
    [1442, 1691, 2579, 1926, 1510, 2001, 2469, 268, 270, 954, 966, 922, 1862, 1859],
    [1442, 2166, 2188, 1443, 1446, 2511, 922],
    [1962, 2188, 1443, 2754, 1491, 1498, 2690, 2679],
    [1497, 2681],
    [1442, 2579, 1926, 1505, 2103, 543],
    [2511, 2810, 1442, 2579, 1926, 1507, 2493, 109, 108, 954, 965, 922, 2471],
    [2205, 1442, 2579, 1926, 1507],
    [2579, 2801, 1496, 2639, 2697, 2681],
    [2511, 2579, 954, 965, 945, 2364, 71],
    [2468, 2471],
    [2234, 954, 2351, 2672, 1496, 965, 2697, 2681],
    [2453, 2670, 2681, 1861, 1858],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12],
  ];
}
