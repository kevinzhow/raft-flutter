// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `messageTranslation`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftMessageTranslationRecipe].
class RaftMessageTranslationRecipeStyle {
  const RaftMessageTranslationRecipeStyle({
    required this.translationOriginal,
    required this.translationOriginalLabel,
    required this.translationStatus,
    required this.translationFailedStatus,
    required this.translationProgressTrack,
    required this.translationAction,
    required this.translationRetryAction,
  });

  /// Slot `translationOriginal`.
  final RaftSlotStyle translationOriginal;

  /// Slot `translationOriginalLabel`.
  final RaftSlotStyle translationOriginalLabel;

  /// Slot `translationStatus`.
  final RaftSlotStyle translationStatus;

  /// Slot `translationFailedStatus`.
  final RaftSlotStyle translationFailedStatus;

  /// Slot `translationProgressTrack`.
  final RaftSlotStyle translationProgressTrack;

  /// Slot `translationAction`.
  final RaftSlotStyle translationAction;

  /// Slot `translationRetryAction`.
  final RaftSlotStyle translationRetryAction;

  Map<String, RaftSlotStyle> get slots => {
    'translationOriginal': translationOriginal,
    'translationOriginalLabel': translationOriginalLabel,
    'translationStatus': translationStatus,
    'translationFailedStatus': translationFailedStatus,
    'translationProgressTrack': translationProgressTrack,
    'translationAction': translationAction,
    'translationRetryAction': translationRetryAction,
  };
}

/// raft-ui recipe `messageTranslation` (`dist/components/message-translation/message-translation.recipe.mjs`, index.mjs:16433).
///
/// Used by: MessageItemTranslationAction, MessageItemTranslationFailedStatus, MessageItemTranslationOriginal, MessageItemTranslationOriginalLabel, MessageItemTranslationProgressTrack, MessageItemTranslationRetryAction, MessageItemTranslationStatus.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftMessageTranslationRecipe {
  static const String recipeName = 'messageTranslation';
  static const List<String> slotNames = [
    'translationOriginal',
    'translationOriginalLabel',
    'translationStatus',
    'translationFailedStatus',
    'translationProgressTrack',
    'translationAction',
    'translationRetryAction',
  ];
  static const List<RaftRecipeAxis> axes = [];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftMessageTranslationRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftMessageTranslationRecipeStyle(
      translationOriginal: s[0],
      translationOriginalLabel: s[1],
      translationStatus: s[2],
      translationFailedStatus: s[3],
      translationProgressTrack: s[4],
      translationAction: s[5],
      translationRetryAction: s[6],
    );
  }

  /// Resolve by raw tailwind-variants props (`{'size': 'md'}`); for tooling and tests.
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [2279, 2217],
    [2053, 1496, 2697, 2681],
    [1908, 1926, 1507, 2217, 1496, 2697, 2681, 475],
    [1908, 1926, 1507, 2217, 1496, 2697, 2713, 475],
    [1698],
    [
      1908,
      1926,
      1506,
      2534,
      1498,
      2670,
      1499,
      2679,
      1378,
      2757,
      1856,
      2322,
      1481,
    ],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 5],
  ];
}
