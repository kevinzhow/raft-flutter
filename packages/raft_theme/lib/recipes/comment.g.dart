// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `comment`.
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

/// raft-ui recipe `comment` (`dist/components/comment/comment.recipe.mjs`, index.mjs:29480).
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
    [2665, 2310],
    [729, 2037, 2886, 1248, 1246, 1247, 2334, 1243],
    [2665, 1518, 2310, 1523, 1586, 2695, 999, 1013, 2479, 969, 2843, 2737, 2460, 1224, 1225, 1231, 1240],
    [729, 180, 2993, 1058, 2695, 1000, 993, 2475, 1937, 735, 2460, 1558],
    [2784],
    [1518, 2310, 2045, 1584, 1575, 2834, 2845, 502, 499, 703, 699, 698, 708, 710, 701, 711, 705, 709, 707, 706],
    [1518, 2310, 1523, 1584, 674],
    [1518, 2310, 2045, 1585, 84],
    [2310, 2920, 2868, 1568, 2843],
    [2741, 2974, 1573, 2861, 2802, 2845],
    [2980, 2721, 2833, 2843, 2724],
    [2665, 2023, 1801, 2741, 2045, 1584, 806, 2974, 2719, 2694, 999, 1013, 2641, 2600, 2507, 1573, 2861, 1568, 2802, 2843, 969, 1058, 1945, 738, 1224, 1225, 1222, 1233, 1232, 1387, 1388, 1384, 1392, 1391, 2460, 1558, 766, 751, 758],
    [2980, 2721, 2833, 2843, 2724, 2075],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 12, 11],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
  ];
}
