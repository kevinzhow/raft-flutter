// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageForwardedBundleItem`.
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

/// raft-ui recipe `messageForwardedBundleItem` (`dist/components/message-forwarded-bundle/message-forwarded-bundle.recipe.mjs`, index.mjs:16180).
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
    [2632, 2647, 2831, 2843],
    [1518, 2310, 1527, 2045, 2177, 1585, 1573, 2861, 2802, 2845],
    [1575, 2842, 1568, 2843],
    [2310, 2170, 2980],
    [1518, 1527, 2345, 1585],
    _classPrefix0,
    [2310, 2920],
    [2741, 1573, 1574, 2845],
    [..._classPrefix0, 1058, 1543, 1548, 1546, 1945, 738, 1551, 1558],
  ];
  static const List<int> _classPrefix0 = [2023, 2170, 2045, 1817, 1584, 2687, 952, 2586, 2522, 2834, 1576, 2843, 502];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7], [0, 1, 2, 3, 4, 8, 6, 7],
  ];
}
