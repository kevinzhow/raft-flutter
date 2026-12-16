// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageTranslation`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftMessageTranslationRecipe].
class RaftMessageTranslationRecipeStyle {
  const RaftMessageTranslationRecipeStyle({
    required this.translationOriginal, required this.translationOriginalLabel,
    required this.translationStatus, required this.translationFailedStatus,
    required this.translationProgressTrack, required this.translationAction,
    required this.translationRetryAction});
  final RaftSlotStyle
    translationOriginal, translationOriginalLabel, translationStatus, translationFailedStatus,
    translationProgressTrack, translationAction, translationRetryAction;
  Map<String, RaftSlotStyle> get slots => {
    'translationOriginal': translationOriginal, 'translationOriginalLabel': translationOriginalLabel,
    'translationStatus': translationStatus, 'translationFailedStatus': translationFailedStatus,
    'translationProgressTrack': translationProgressTrack, 'translationAction': translationAction,
    'translationRetryAction': translationRetryAction};
}

/// raft-ui recipe `messageTranslation` (`dist/components/message-translation/message-translation.recipe.mjs`, index.mjs:16830).
///
/// Used by: MessageItemTranslationAction, MessageItemTranslationFailedStatus, MessageItemTranslationOriginal, MessageItemTranslationOriginalLabel, MessageItemTranslationProgressTrack, MessageItemTranslationRetryAction, MessageItemTranslationStatus.
abstract final class RaftMessageTranslationRecipe {
  static const String recipeName = 'messageTranslation';
  static const List<String> slotNames = [
    'translationOriginal', 'translationOriginalLabel', 'translationStatus', 'translationFailedStatus',
    'translationProgressTrack', 'translationAction', 'translationRetryAction'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftMessageTranslationRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftMessageTranslationRecipeStyle(
      translationOriginal: s[0], translationOriginalLabel: s[1], translationStatus: s[2],
      translationFailedStatus: s[3], translationProgressTrack: s[4], translationAction: s[5],
      translationRetryAction: s[6]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2411, 2344],
    [2177, 1573, 2861, 2845],
    [2023, 2045, 1585, 2344, 1573, 2861, 2845, 501],
    [2023, 2045, 1585, 2344, 1573, 2861, 2877, 501],
    [1787],
    [2023, 2045, 1584, 2690, 1575, 2834, 1576, 2843, 1452, 2923, 1951, 2460, 1558],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 5],
  ];
}
