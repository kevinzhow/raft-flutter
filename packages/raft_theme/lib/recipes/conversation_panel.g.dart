// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `conversationPanel`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftConversationPanelRecipe].
class RaftConversationPanelRecipeStyle {
  const RaftConversationPanelRecipeStyle({
    required this.root, required this.content, required this.tabs, required this.footer});
  final RaftSlotStyle root, content, tabs, footer;
  Map<String, RaftSlotStyle> get slots => {'root': root, 'content': content, 'tabs': tabs, 'footer': footer};
}

/// raft-ui recipe `conversationPanel` (`dist/components/conversation-panel/conversation-panel.recipe.mjs`, index.mjs:6099).
///
/// Used by: ConversationPanelContent, ConversationPanelFooter, ConversationPanelRoot, ConversationPanelTabs, ProfilePanelBody.
abstract final class RaftConversationPanelRecipe {
  static const String recipeName = 'conversationPanel';
  static const List<String> slotNames = ['root', 'content', 'tabs', 'footer'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftConversationPanelRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftConversationPanelRecipeStyle(root: s[0], content: s[1], tabs: s[2], footer: s[3]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1518, 1822, 2288, 2310, 1519, 1523, 968, 1575, 2843, 1959, 1953],
    [1518, 2288, 2310, 1519, 1523, 968],
    [2741, 1002, 1014, 968, 146, 147, 149, 148, 2111, 2202, 145, 2201],
    [2605, 968, 1959, 1953],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3],
  ];
}
