// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageForwardedBundle`.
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

/// raft-ui recipe `messageForwardedBundle` (`dist/components/message-forwarded-bundle/message-forwarded-bundle.recipe.mjs`, index.mjs:16158).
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
    [2348],
    [1522, 1531, 2049, 2053, 1590],
    [1522, 2314, 2049, 1590],
    [2027, 2748, 2049, 1588, 2849, 1572, 2855, 504],
    [2748, 1577, 2868, 2852],
    [2314, 2927, 2027, 2049, 1588, 2697, 2841, 1580, 2852, 1456, 2930, 1953, 1955, 2464, 1562, 504],
    [2314, 2927, 2027, 2049, 1588, 2841, 2852, 504],
    [2672],
    [2027, 2049, 1588, 2697, 2849, 1580, 2850, 1456, 2930, 1955, 2464, 1562],
    [2672, 2091, 2468, 2087, 1447],
    [2348, 2977, 2177],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8], [0, 1, 2, 3, 4, 5, 6, 9, 8], [0, 1, 2, 3, 4, 5, 6, 7, 8],
    [10, 1, 2, 3, 4, 5, 6, 7, 8], [10, 1, 2, 3, 4, 5, 6, 9, 8], [10, 1, 2, 3, 4, 5, 6, 7, 8],
    [0, 1, 2, 3, 4, 5, 6, 7, 8], [0, 1, 2, 3, 4, 5, 6, 9, 8], [0, 1, 2, 3, 4, 5, 6, 7, 8],
  ];
}
