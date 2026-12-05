// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageQuotedPreview`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftMessageQuotedPreviewRecipe].
class RaftMessageQuotedPreviewRecipeStyle {
  const RaftMessageQuotedPreviewRecipeStyle({
    required this.root, required this.content, required this.header, required this.channel,
    required this.thread, required this.author, required this.authorName, required this.authorMeta,
    required this.authorDelegatedBy, required this.timestamp, required this.text, required this.attachments,
    required this.attachment, required this.loading, required this.unavailable});
  final RaftSlotStyle
    root, content, header, channel, thread, author, authorName, authorMeta, authorDelegatedBy, timestamp,
    text, attachments, attachment, loading, unavailable;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'content': content, 'header': header, 'channel': channel, 'thread': thread,
    'author': author, 'authorName': authorName, 'authorMeta': authorMeta,
    'authorDelegatedBy': authorDelegatedBy, 'timestamp': timestamp, 'text': text, 'attachments': attachments,
    'attachment': attachment, 'loading': loading, 'unavailable': unavailable};
}

/// raft-ui recipe `messageQuotedPreview` (`dist/components/message-quoted-preview/message-quoted-preview.recipe.mjs`, index.mjs:14794).
///
/// Used by: MessageQuotedPreview, MessageQuotedPreviewAttachment, MessageQuotedPreviewAttachments, MessageQuotedPreviewAuthor, MessageQuotedPreviewAuthorDelegatedBy, MessageQuotedPreviewAuthorMeta, MessageQuotedPreviewAuthorName, MessageQuotedPreviewChannel, MessageQuotedPreviewContent, MessageQuotedPreviewHeader, MessageQuotedPreviewLoading, MessageQuotedPreviewText, MessageQuotedPreviewThread, MessageQuotedPreviewTimestamp, MessageQuotedPreviewUnavailable.
abstract final class RaftMessageQuotedPreviewRecipe {
  static const String recipeName = 'messageQuotedPreview';
  static const List<String> slotNames = [
    'root', 'content', 'header', 'channel', 'thread', 'author', 'authorName', 'authorMeta',
    'authorDelegatedBy', 'timestamp', 'text', 'attachments', 'attachment', 'loading', 'unavailable'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftMessageQuotedPreviewRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftMessageQuotedPreviewRecipeStyle(
      root: s[0], content: s[1], header: s[2], channel: s[3], thread: s[4], author: s[5], authorName: s[6],
      authorMeta: s[7], authorDelegatedBy: s[8], timestamp: s[9], text: s[10], attachments: s[11],
      attachment: s[12], loading: s[13], unavailable: s[14]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2797, 2545, 952, 963, 966, 945, 2373, 2684],
    [2188, 2335],
    [1442, 2188, 1926, 1811, 1507, 2335, 2349],
    [1908, 1928, 1506, 2678, 1499, 2681, 476, 470],
    [1908, 2188, 1926, 1507],
    [2754, 2678, 1491, 2684],
    [2754, 2670, 2681],
    [2579, 2801, 2678, 2684],
    [2205, 2579, 1496, 2697, 2639, 2681],
    [1956, 2669, 2684],
    [1442, 1450, 1507, 2218],
    [1908, 1926, 1718, 1506, 2538, 907, 2476, 1496, 2697, 2684, 476],
    [2797, 771, 2545, 952, 963, 966, 945, 2373],
    [949, 2797, 2694, 963, 966, 2373, 2669, 2681, 2322, 1481],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13],
  ];
}
