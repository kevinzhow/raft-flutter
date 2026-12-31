// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageQuotedPreview`.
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

/// raft-ui recipe `messageQuotedPreview` (`dist/components/message-quoted-preview/message-quoted-preview.recipe.mjs`, index.mjs:15191).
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
    [2977, 2708, 1004, 997, 1015, 1018, 2520, 2855],
    [2314, 2479],
    [1522, 2314, 2049, 1908, 1589, 2479, 2493],
    [2027, 2051, 1588, 2849, 1580, 2852, 504, 498],
    [2027, 2314, 2049, 1589],
    [2927, 2849, 1572, 2855],
    [2927, 2841, 2852],
    [2748, 2981, 2849, 2855],
    [2332, 2748, 1577, 2868, 2809, 2852],
    [2079, 2840, 2855],
    [1522, 1531, 1589, 2349],
    [2027, 2049, 1821, 1588, 2694, 956, 2636, 1577, 2868, 2855, 504],
    [2977, 812, 2708, 1004, 997, 1015, 1018, 2520],
    [1001, 2977, 2865, 1015, 1018, 2520, 2840, 2852, 2464, 1562],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13],
  ];
}
