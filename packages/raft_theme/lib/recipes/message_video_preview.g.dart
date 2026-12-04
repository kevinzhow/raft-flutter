// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `messageVideoPreview`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftMessageVideoPreviewRecipe].
class RaftMessageVideoPreviewRecipeStyle {
  const RaftMessageVideoPreviewRecipeStyle({
    required this.root,
    required this.media,
    required this.fallback,
    required this.failureContent,
    required this.failureIcon,
    required this.failureTitle,
    required this.failureAction,
    required this.action,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `media`.
  final RaftSlotStyle media;

  /// Slot `fallback`.
  final RaftSlotStyle fallback;

  /// Slot `failureContent`.
  final RaftSlotStyle failureContent;

  /// Slot `failureIcon`.
  final RaftSlotStyle failureIcon;

  /// Slot `failureTitle`.
  final RaftSlotStyle failureTitle;

  /// Slot `failureAction`.
  final RaftSlotStyle failureAction;

  /// Slot `action`.
  final RaftSlotStyle action;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'media': media,
    'fallback': fallback,
    'failureContent': failureContent,
    'failureIcon': failureIcon,
    'failureTitle': failureTitle,
    'failureAction': failureAction,
    'action': action,
  };
}

/// raft-ui recipe `messageVideoPreview` (`dist/components/message-attachment/message-video-preview.recipe.mjs`, index.mjs:16122).
///
/// Used by: MessageVideoPreview, MessageVideoPreviewAction, MessageVideoPreviewFailureAction, MessageVideoPreviewFailureContent, MessageVideoPreviewFailureIcon, MessageVideoPreviewFailureTitle, MessageVideoPreviewFallback, MessageVideoPreviewMedia.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftMessageVideoPreviewRecipe {
  static const String recipeName = 'messageVideoPreview';
  static const List<String> slotNames = [
    'root',
    'media',
    'fallback',
    'failureContent',
    'failureIcon',
    'failureTitle',
    'failureAction',
    'action',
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

  static RaftMessageVideoPreviewRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftMessageVideoPreviewRecipeStyle(
      root: s[0],
      media: s[1],
      fallback: s[2],
      failureContent: s[3],
      failureIcon: s[4],
      failureTitle: s[5],
      failureAction: s[6],
      action: s[7],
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
    [1677, 2511, 808, 2797, 2327, 899, 2694, 2044, 2539, 951, 965, 902],
    [949, 2620, 899, 2298],
    [1442, 2620, 1926, 1931, 899, 2714],
    [1442, 2026, 1446, 1926, 2481, 2672, 1508, 1498, 2670, 1499],
    [481, 489],
    [],
    [
      1908,
      1008,
      1926,
      1506,
      952,
      945,
      2335,
      2715,
      686,
      1378,
      2757,
      1855,
      1856,
      2318,
      2323,
      2325,
      1472,
      486,
    ],
    [
      697,
      1442,
      1926,
      1931,
      2320,
      2323,
      2325,
      1467,
      1392,
      473,
      2730,
      2520,
      2603,
      2538,
      953,
      967,
      923,
      2679,
      1850,
      704,
      2322,
      1481,
      1390,
      1387,
      1388,
      1403,
      477,
    ],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7],
  ];
}
