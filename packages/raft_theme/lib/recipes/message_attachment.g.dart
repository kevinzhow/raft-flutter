// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageAttachment`.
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

/// raft-ui recipe `messageAttachment` (`dist/components/message-attachment/message-attachment.recipe.mjs`, index.mjs:15840).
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
    [1522, 2158, 1531, 2051, 1590],
    [1734, 2672, 2027, 1798, 2950, 2320, 2147, 2748, 1527, 2469, 2865, 2702, 1003, 1017, 973, 2653, 2598, 2520, 2850, 2464, 1951, 742, 1562, 429],
    [1001, 2977, 2174, 2748, 2927, 2585, 1579, 2840, 1580, 2850],
    [2355, 1522, 2977, 2314, 2174, 2049, 2053, 1590, 1577, 2868, 2852],
    [2314, 1523, 2927],
    [2332, 2027, 2748, 2049, 1588, 2735, 512, 501],
    [2347, 2027, 2748, 2049, 2981, 501, 2585, 1577, 2868, 2852, 504],
    [1595],
    [1589],
    [2876],
    [2846],
    [2672, 1522, 2049, 2054, 866, 861, 884, 501, 191, 2186, 2770, 2733, 2701, 2850, 2464, 1940, 739, 1562, 505],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
  ];
}
