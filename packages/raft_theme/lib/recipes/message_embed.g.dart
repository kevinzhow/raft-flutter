// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageEmbed`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `size` axis of `messageEmbed`; `css` is the value as written in the raft-ui source.
enum RaftMessageEmbedRecipeSize {
  item('item'), content('content');
  const RaftMessageEmbedRecipeSize(this.css); final String css;
}

/// Resolved slots of [RaftMessageEmbedRecipe].
class RaftMessageEmbedRecipeStyle {
  const RaftMessageEmbedRecipeStyle({
    required this.root, required this.header, required this.content, required this.cover, required this.footer});
  final RaftSlotStyle root, header, content, cover, footer;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'header': header, 'content': content, 'cover': cover, 'footer': footer};
}

/// raft-ui recipe `messageEmbed` (`dist/components/message-embed/message-embed.recipe.mjs`, index.mjs:8655).
///
/// Used by: AppLinkCard, AppLinkCardPlaceholder, MessageEmbed, MessageEmbedContent, MessageEmbedCover, MessageEmbedFooter, MessageEmbedHeader, MessageReplies.
abstract final class RaftMessageEmbedRecipe {
  static const String recipeName = 'messageEmbed';
  static const List<String> slotNames = ['root', 'header', 'content', 'cover', 'footer'];
  static const List<RaftRecipeAxis> axes = [RaftRecipeAxis('size', ['item', 'content'], null, true)];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftMessageEmbedRecipeStyle resolve({
    RaftMessageEmbedRecipeSize? size, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([size?.css], states, tokens);
    return RaftMessageEmbedRecipeStyle(root: s[0], header: s[1], content: s[2], cover: s[3], footer: s[4]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    _classPrefix0,
    [2314, 2639, 2653],
    [2314],
    [2672, 2573, 908, 866, 893],
    [..._classPrefix1, 2159, 2128],
    [..._classPrefix1, 2163],
  ];
  static const List<int> _classPrefix0 = [1631, 1001, 2314, 2865, 2702, 1003, 1017, 973, 2464, 1562, 1105, 1102, 1104, 1101, 2375, 2374, 2377, 2376];
  static const List<int> _classPrefix1 = [..._classPrefix0, 2977];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 1], [4, 1, 2, 3, 1], [5, 1, 2, 3, 1],
  ];
}
