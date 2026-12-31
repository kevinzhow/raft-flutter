// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `searchMessage`.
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

/// raft-ui recipe `searchMessage` (`dist/components/search/search-message.recipe.mjs`, index.mjs:27052).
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
    [2977, 2865, 1001, 2708, 1004, 2850, 2666, 2082, 2672, 2047, 997, 2744, 2464, 531, 532, 533, 2212, 530, 2597, 2529, 908, 866, 931, 876, 884, 897, 909, 900, 912, 877, 2388, 2387, 2389, 2385, 2386, 1470, 1130, 1142, 1541, 1542],
    [1522, 2049, 2314, 1529, 1589, 1577, 2868, 2852],
    [2314, 2079, 2347, 1579, 2840, 2855],
    [2314, 2749, 2927],
    [2027, 2049, 1588, 2748, 503],
    [2027, 2049, 2453, 2748, 1589, 2981, 1579, 2840, 1572, 2850],
    [2332, 2314, 2927],
    [722, 2711, 1000, 2644, 2669, 1039, 2729, 2874],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7],
  ];
}
