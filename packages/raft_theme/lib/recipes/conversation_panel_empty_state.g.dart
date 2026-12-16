// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `conversationPanelEmptyState`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftConversationPanelEmptyStateRecipe].
class RaftConversationPanelEmptyStateRecipeStyle {
  const RaftConversationPanelEmptyStateRecipeStyle({
    required this.root, required this.brand, required this.brandMark});
  final RaftSlotStyle root, brand, brandMark;
  Map<String, RaftSlotStyle> get slots => {'root': root, 'brand': brand, 'brandMark': brandMark};
}

/// raft-ui recipe `conversationPanelEmptyState` (`dist/components/conversation-panel/conversation-panel-empty-state.mjs`, index.mjs:6180).
///
/// Used by: ConversationPanelEmptyState, ConversationPanelEmptyStateBrand, ConversationPanelEmptyStateBrandMark.
abstract final class RaftConversationPanelEmptyStateRecipe {
  static const String recipeName = 'conversationPanelEmptyState';
  static const List<String> slotNames = ['root', 'brand', 'brandMark'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftConversationPanelEmptyStateRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftConversationPanelEmptyStateRecipeStyle(root: s[0], brand: s[1], brandMark: s[2]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1518, 1822, 2288, 2310, 1519, 1523, 2045, 2050, 2836, 1586, 2624, 2652, 1575, 2854, 1568, 2365, 2848],
    [2741, 2178, 2023, 2701, 2475, 2845],
    [2665, 1518, 2045, 2050, 373, 393, 2766, 2466, 2701, 383, 385],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2],
  ];
}
