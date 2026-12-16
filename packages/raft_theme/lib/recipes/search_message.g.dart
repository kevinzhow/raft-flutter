// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `searchMessage`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftSearchMessageRecipe].
class RaftSearchMessageRecipeStyle {
  const RaftSearchMessageRecipeStyle({
    required this.message, required this.messageHeader, required this.messageBody, required this.messageMeta,
    required this.messageThreadMeta, required this.messageSender, required this.messageTimestamp,
    required this.messageMatch});
  final RaftSlotStyle
    message, messageHeader, messageBody, messageMeta, messageThreadMeta, messageSender, messageTimestamp,
    messageMatch;
  Map<String, RaftSlotStyle> get slots => {
    'message': message, 'messageHeader': messageHeader, 'messageBody': messageBody,
    'messageMeta': messageMeta, 'messageThreadMeta': messageThreadMeta, 'messageSender': messageSender,
    'messageTimestamp': messageTimestamp, 'messageMatch': messageMatch};
}

/// raft-ui recipe `searchMessage` (`dist/components/search/search-message.recipe.mjs`, index.mjs:27047).
///
/// Used by: SearchMessageResult, SearchMessageResultBody, SearchMessageResultHeader, SearchMessageResultMatch, SearchMessageResultMeta, SearchMessageResultSender, SearchMessageResultThreadMeta, SearchMessageResultTimestamp, SearchThreadMessageResult.
abstract final class RaftSearchMessageRecipe {
  static const String recipeName = 'searchMessage';
  static const List<String> slotNames = [
    'message', 'messageHeader', 'messageBody', 'messageMeta', 'messageThreadMeta', 'messageSender',
    'messageTimestamp', 'messageMatch'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftSearchMessageRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftSearchMessageRecipeStyle(
      message: s[0], messageHeader: s[1], messageBody: s[2], messageMeta: s[3], messageThreadMeta: s[4],
      messageSender: s[5], messageTimestamp: s[6], messageMatch: s[7]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2970, 2858, 997, 2701, 1000, 2843, 2659, 2078, 2665, 2043, 993, 2737, 2460, 529, 530, 531, 2208, 528, 2590, 2525, 904, 862, 927, 872, 880, 893, 905, 896, 908, 873, 2384, 2383, 2385, 2381, 2382, 1466, 1126, 1138, 1537, 1538],
    [1518, 2045, 2310, 1525, 1585, 1573, 2861, 2845],
    [2310, 2075, 2343, 1575, 2833, 2848],
    [2310, 2742, 2920],
    [2023, 2045, 1584, 2741, 501],
    [2023, 2045, 2449, 2741, 1585, 2974, 1575, 2833, 1568, 2843],
    [2328, 2310, 2920],
    [718, 2704, 996, 2637, 2662, 1035, 2722, 2867],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7],
  ];
}
