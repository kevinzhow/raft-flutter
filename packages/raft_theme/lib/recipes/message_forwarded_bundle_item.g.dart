// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageForwardedBundleItem`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `action` axis of `messageForwardedBundleItem` (default `static`); `css` is the value as written in the raft-ui source.
enum RaftMessageForwardedBundleItemRecipeAction {
  static_('static'), interactive('interactive');
  const RaftMessageForwardedBundleItemRecipeAction(this.css); final String css;
}

/// Resolved slots of [RaftMessageForwardedBundleItemRecipe].
class RaftMessageForwardedBundleItemRecipeStyle {
  const RaftMessageForwardedBundleItemRecipeStyle({
    required this.root, required this.meta, required this.author, required this.itemContent,
    required this.attachments, required this.attachment, required this.attachmentName,
    required this.attachmentMeta});
  final RaftSlotStyle
    root, meta, author, itemContent, attachments, attachment, attachmentName, attachmentMeta;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'meta': meta, 'author': author, 'itemContent': itemContent, 'attachments': attachments,
    'attachment': attachment, 'attachmentName': attachmentName, 'attachmentMeta': attachmentMeta};
}

/// raft-ui recipe `messageForwardedBundleItem` (`dist/components/message-forwarded-bundle/message-forwarded-bundle.recipe.mjs`, index.mjs:16185).
///
/// Used by: MessageForwardedBundleAttachment, MessageForwardedBundleAttachmentMeta, MessageForwardedBundleAttachmentName, MessageForwardedBundleAttachments, MessageForwardedBundleItem, MessageForwardedBundleItemAuthor, MessageForwardedBundleItemContent, MessageForwardedBundleItemMeta.
abstract final class RaftMessageForwardedBundleItemRecipe {
  static const String recipeName = 'messageForwardedBundleItem';
  static const List<String> slotNames = [
    'root', 'meta', 'author', 'itemContent', 'attachments', 'attachment', 'attachmentName', 'attachmentMeta'
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('action', ['static', 'interactive'], 'static', false)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftMessageForwardedBundleItemRecipeStyle resolve({
    RaftMessageForwardedBundleItemRecipeAction? action, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([action?.css], states, tokens);
    return RaftMessageForwardedBundleItemRecipeStyle(
      root: s[0], meta: s[1], author: s[2], itemContent: s[3], attachments: s[4], attachment: s[5],
      attachmentName: s[6], attachmentMeta: s[7]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2639, 2654, 2838, 2850],
    [1522, 2314, 1531, 2049, 2181, 1589, 1577, 2868, 2809, 2852],
    [1579, 2849, 1572, 2850],
    [2314, 2174, 2987],
    [1522, 1531, 2349, 1589],
    _classPrefix0,
    [2314, 2927],
    [2748, 1577, 1578, 2852],
    [..._classPrefix0, 1062, 1547, 1552, 1550, 1949, 742, 1555, 1562],
  ];
  static const List<int> _classPrefix0 = [2027, 2174, 2049, 1821, 1588, 2694, 956, 2593, 2526, 2841, 1580, 2850, 504];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7], [0, 1, 2, 3, 4, 8, 6, 7],
  ];
}
