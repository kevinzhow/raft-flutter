// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `comment`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftCommentRecipe].
class RaftCommentRecipeStyle {
  const RaftCommentRecipeStyle({
    required this.margin, required this.marginItem, required this.card, required this.cardTrigger,
    required this.cardQuote, required this.cardMeta, required this.entry, required this.entryHeader,
    required this.entryAuthor, required this.entryTime, required this.entryBody, required this.marker});
  final RaftSlotStyle
    margin, marginItem, card, cardTrigger, cardQuote, cardMeta, entry, entryHeader, entryAuthor, entryTime,
    entryBody, marker;
  Map<String, RaftSlotStyle> get slots => {
    'margin': margin, 'marginItem': marginItem, 'card': card, 'cardTrigger': cardTrigger,
    'cardQuote': cardQuote, 'cardMeta': cardMeta, 'entry': entry, 'entryHeader': entryHeader,
    'entryAuthor': entryAuthor, 'entryTime': entryTime, 'entryBody': entryBody, 'marker': marker};
}

/// raft-ui recipe `comment` (`dist/components/comment/comment.recipe.mjs`, index.mjs:29485).
///
/// Used by: CommentCard, CommentCardMeta, CommentCardQuote, CommentCardTrigger, CommentEntry, CommentEntryAuthor, CommentEntryBody, CommentEntryHeader, CommentEntryTime, CommentMargin, CommentMarginItem, CommentMarker.
abstract final class RaftCommentRecipe {
  static const String recipeName = 'comment';
  static const List<String> slotNames = [
    'margin', 'marginItem', 'card', 'cardTrigger', 'cardQuote', 'cardMeta', 'entry', 'entryHeader',
    'entryAuthor', 'entryTime', 'entryBody', 'marker'
  ];
  static const List<RaftRecipeAxis> axes = [RaftRecipeAxis('clamp', ['true', 'false'], null, true)];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftCommentRecipeStyle resolve({
    bool? clamp, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([clamp?.toString()], states, tokens);
    return RaftCommentRecipeStyle(
      margin: s[0], marginItem: s[1], card: s[2], cardTrigger: s[3], cardQuote: s[4], cardMeta: s[5],
      entry: s[6], entryHeader: s[7], entryAuthor: s[8], entryTime: s[9], entryBody: s[10], marker: s[11]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2672, 2314],
    [733, 2041, 2893, 1252, 1250, 1251, 2338, 1247],
    [2672, 1522, 2314, 1527, 1590, 2702, 1003, 1017, 2483, 973, 2850, 2744, 2464, 1228, 1229, 1235, 1244],
    [733, 181, 3000, 1062, 2702, 1004, 997, 2479, 1941, 739, 2464, 1562],
    [2791],
    [1522, 2314, 2049, 1588, 1579, 2841, 2852, 504, 501, 707, 703, 702, 712, 714, 705, 715, 709, 713, 711, 710],
    [1522, 2314, 1527, 1588, 678],
    [1522, 2314, 2049, 1589, 84],
    [2314, 2927, 2875, 1572, 2850],
    [2748, 2981, 1577, 2868, 2809, 2852],
    [2987, 2728, 2840, 2850, 2731],
    [2672, 2027, 1805, 2748, 2049, 1588, 810, 2981, 2726, 2701, 1003, 1017, 2648, 2607, 2511, 1577, 2868, 1572, 2809, 2850, 973, 1062, 1949, 742, 1228, 1229, 1226, 1237, 1236, 1391, 1392, 1388, 1396, 1395, 2464, 1562, 770, 755, 762],
    [2987, 2728, 2840, 2850, 2731, 2079],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 12, 11],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
  ];
}
