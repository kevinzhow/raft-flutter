// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageAttachment`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftMessageAttachmentRecipe].
class RaftMessageAttachmentRecipeStyle {
  const RaftMessageAttachmentRecipeStyle({
    required this.group, required this.card, required this.title, required this.meta, required this.metaStart,
    required this.metaEnd, required this.summary, required this.commentSummary, required this.diffSummary,
    required this.diffAddition, required this.diffDeletion, required this.action});
  final RaftSlotStyle
    group, card, title, meta, metaStart, metaEnd, summary, commentSummary, diffSummary, diffAddition,
    diffDeletion, action;
  Map<String, RaftSlotStyle> get slots => {
    'group': group, 'card': card, 'title': title, 'meta': meta, 'metaStart': metaStart, 'metaEnd': metaEnd,
    'summary': summary, 'commentSummary': commentSummary, 'diffSummary': diffSummary,
    'diffAddition': diffAddition, 'diffDeletion': diffDeletion, 'action': action};
}

/// raft-ui recipe `messageAttachment` (`dist/components/message-attachment/message-attachment.recipe.mjs`, index.mjs:15835).
///
/// Used by: MessageAttachmentAction, MessageAttachmentCard, MessageAttachmentCommentSummary, MessageAttachmentDiffAddition, MessageAttachmentDiffDeletion, MessageAttachmentDiffSummary, MessageAttachmentGroup, MessageAttachmentMeta, MessageAttachmentMetaEnd, MessageAttachmentMetaStart, MessageAttachmentSummary, MessageAttachmentTitle.
abstract final class RaftMessageAttachmentRecipe {
  static const String recipeName = 'messageAttachment';
  static const List<String> slotNames = [
    'group', 'card', 'title', 'meta', 'metaStart', 'metaEnd', 'summary', 'commentSummary', 'diffSummary',
    'diffAddition', 'diffDeletion', 'action'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftMessageAttachmentRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftMessageAttachmentRecipeStyle(
      group: s[0], card: s[1], title: s[2], meta: s[3], metaStart: s[4], metaEnd: s[5], summary: s[6],
      commentSummary: s[7], diffSummary: s[8], diffAddition: s[9], diffDeletion: s[10], action: s[11]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1518, 2154, 1527, 2047, 1586],
    [1730, 2665, 2023, 1794, 2943, 2316, 2143, 2741, 1523, 2465, 2858, 2695, 999, 1013, 969, 2646, 2591, 2516, 2843, 2460, 1947, 738, 1558, 427],
    [997, 2970, 2170, 2741, 2920, 2578, 1575, 2833, 1576, 2843],
    [2351, 1518, 2970, 2310, 2170, 2045, 2049, 1586, 1573, 2861, 2845],
    [2310, 1519, 2920],
    [2328, 2023, 2741, 2045, 1584, 2728, 510, 499],
    [2343, 2023, 2741, 2045, 2974, 499, 2578, 1573, 2861, 2845, 502],
    [1591],
    [1585],
    [2869],
    [2839],
    [2665, 1518, 2045, 2050, 862, 857, 880, 499, 190, 2182, 2763, 2726, 2694, 2843, 2460, 1936, 735, 1558, 503],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
  ];
}
