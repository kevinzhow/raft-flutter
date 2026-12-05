// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageForwardedBundle`.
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

/// raft-ui recipe `messageForwardedBundle` (`dist/components/message-forwarded-bundle/message-forwarded-bundle.recipe.mjs`, index.mjs:15756).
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
    [2217],
    [1442, 1450, 1926, 1930, 1508],
    [1442, 2188, 1926, 1508],
    [1908, 2579, 1926, 1506, 2678, 1491, 2684, 476],
    [2579, 1496, 2697, 2681],
    [2188, 2754, 1908, 1926, 1506, 2534, 2670, 1499, 2681, 1378, 2757, 1854, 1856, 2322, 1481, 476],
    [2188, 2754, 1908, 1926, 1506, 2670, 2681, 476],
    [2511],
    [1908, 1926, 1506, 2534, 2678, 1499, 2679, 1378, 2757, 1856, 2322, 1481],
    [2511, 1968, 2326, 1964, 1373],
    [2217, 2797, 2049],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8], [0, 1, 2, 3, 4, 5, 6, 9, 8], [0, 1, 2, 3, 4, 5, 6, 7, 8],
    [10, 1, 2, 3, 4, 5, 6, 7, 8], [10, 1, 2, 3, 4, 5, 6, 9, 8], [10, 1, 2, 3, 4, 5, 6, 7, 8],
    [0, 1, 2, 3, 4, 5, 6, 7, 8], [0, 1, 2, 3, 4, 5, 6, 9, 8], [0, 1, 2, 3, 4, 5, 6, 7, 8],
  ];
}
