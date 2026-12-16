// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageForwardedBundle`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftMessageForwardedBundleRecipe].
class RaftMessageForwardedBundleRecipeStyle {
  const RaftMessageForwardedBundleRecipeStyle({
    required this.root, required this.header, required this.headerContent, required this.headerLabel,
    required this.headerCount, required this.source, required this.sourceLabel, required this.items,
    required this.footerAction});
  final RaftSlotStyle
    root, header, headerContent, headerLabel, headerCount, source, sourceLabel, items, footerAction;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'header': header, 'headerContent': headerContent, 'headerLabel': headerLabel,
    'headerCount': headerCount, 'source': source, 'sourceLabel': sourceLabel, 'items': items,
    'footerAction': footerAction};
}

/// raft-ui recipe `messageForwardedBundle` (`dist/components/message-forwarded-bundle/message-forwarded-bundle.recipe.mjs`, index.mjs:16153).
///
/// Used by: MessageForwardedBundle, MessageForwardedBundleFooterAction, MessageForwardedBundleHeader, MessageForwardedBundleHeaderContent, MessageForwardedBundleHeaderCount, MessageForwardedBundleHeaderLabel, MessageForwardedBundleItems, MessageForwardedBundleSource, MessageForwardedBundleSourceLabel.
abstract final class RaftMessageForwardedBundleRecipe {
  static const String recipeName = 'messageForwardedBundle';
  static const List<String> slotNames = [
    'root', 'header', 'headerContent', 'headerLabel', 'headerCount', 'source', 'sourceLabel', 'items',
    'footerAction'
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('fullWidth', ['true', 'false'], null, true),
    RaftRecipeAxis('collapsed', ['true', 'false'], null, true)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftMessageForwardedBundleRecipeStyle resolve({
    bool? fullWidth, bool? collapsed, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([fullWidth?.toString(), collapsed?.toString()], states, tokens);
    return RaftMessageForwardedBundleRecipeStyle(
      root: s[0], header: s[1], headerContent: s[2], headerLabel: s[3], headerCount: s[4], source: s[5],
      sourceLabel: s[6], items: s[7], footerAction: s[8]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2344],
    [1518, 1527, 2045, 2049, 1586],
    [1518, 2310, 2045, 1586],
    [2023, 2741, 2045, 1584, 2842, 1568, 2848, 502],
    [2741, 1573, 2861, 2845],
    [2310, 2920, 2023, 2045, 1584, 2690, 2834, 1576, 2845, 1452, 2923, 1949, 1951, 2460, 1558, 502],
    [2310, 2920, 2023, 2045, 1584, 2834, 2845, 502],
    [2665],
    [2023, 2045, 1584, 2690, 2842, 1576, 2843, 1452, 2923, 1951, 2460, 1558],
    [2665, 2087, 2464, 2083, 1443],
    [2344, 2970, 2173],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8], [0, 1, 2, 3, 4, 5, 6, 9, 8], [0, 1, 2, 3, 4, 5, 6, 7, 8],
    [10, 1, 2, 3, 4, 5, 6, 7, 8], [10, 1, 2, 3, 4, 5, 6, 9, 8], [10, 1, 2, 3, 4, 5, 6, 7, 8],
    [0, 1, 2, 3, 4, 5, 6, 7, 8], [0, 1, 2, 3, 4, 5, 6, 9, 8], [0, 1, 2, 3, 4, 5, 6, 7, 8],
  ];
}
