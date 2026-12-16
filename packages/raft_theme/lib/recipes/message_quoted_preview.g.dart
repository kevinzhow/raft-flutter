// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageQuotedPreview`.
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

/// raft-ui recipe `messageQuotedPreview` (`dist/components/message-quoted-preview/message-quoted-preview.recipe.mjs`, index.mjs:15186).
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
    [2970, 2701, 1000, 993, 1011, 1014, 2516, 2848],
    [2310, 2475],
    [1518, 2310, 2045, 1904, 1585, 2475, 2489],
    [2023, 2047, 1584, 2842, 1576, 2845, 502, 496],
    [2023, 2310, 2045, 1585],
    [2920, 2842, 1568, 2848],
    [2920, 2834, 2845],
    [2741, 2974, 2842, 2848],
    [2328, 2741, 1573, 2861, 2802, 2845],
    [2075, 2833, 2848],
    [1518, 1527, 1585, 2345],
    [2023, 2045, 1817, 1584, 2687, 952, 2629, 1573, 2861, 2848, 502],
    [2970, 808, 2701, 1000, 993, 1011, 1014, 2516],
    [997, 2970, 2858, 1011, 1014, 2516, 2833, 2845, 2460, 1558],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13],
  ];
}
