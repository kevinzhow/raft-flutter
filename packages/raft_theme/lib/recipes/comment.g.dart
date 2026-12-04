// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `comment`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftCommentRecipe].
class RaftCommentRecipeStyle {
  const RaftCommentRecipeStyle({
    required this.margin,
    required this.marginItem,
    required this.card,
    required this.cardTrigger,
    required this.cardQuote,
    required this.cardMeta,
    required this.entry,
    required this.entryHeader,
    required this.entryAuthor,
    required this.entryTime,
    required this.entryBody,
    required this.marker,
  });

  /// Slot `margin`.
  final RaftSlotStyle margin;

  /// Slot `marginItem`.
  final RaftSlotStyle marginItem;

  /// Slot `card`.
  final RaftSlotStyle card;

  /// Slot `cardTrigger`.
  final RaftSlotStyle cardTrigger;

  /// Slot `cardQuote`.
  final RaftSlotStyle cardQuote;

  /// Slot `cardMeta`.
  final RaftSlotStyle cardMeta;

  /// Slot `entry`.
  final RaftSlotStyle entry;

  /// Slot `entryHeader`.
  final RaftSlotStyle entryHeader;

  /// Slot `entryAuthor`.
  final RaftSlotStyle entryAuthor;

  /// Slot `entryTime`.
  final RaftSlotStyle entryTime;

  /// Slot `entryBody`.
  final RaftSlotStyle entryBody;

  /// Slot `marker`.
  final RaftSlotStyle marker;

  Map<String, RaftSlotStyle> get slots => {
    'margin': margin,
    'marginItem': marginItem,
    'card': card,
    'cardTrigger': cardTrigger,
    'cardQuote': cardQuote,
    'cardMeta': cardMeta,
    'entry': entry,
    'entryHeader': entryHeader,
    'entryAuthor': entryAuthor,
    'entryTime': entryTime,
    'entryBody': entryBody,
    'marker': marker,
  };
}

/// raft-ui recipe `comment` (`dist/components/comment/comment.recipe.mjs`, index.mjs:28673).
///
/// Used by: CommentCard, CommentCardMeta, CommentCardQuote, CommentCardTrigger, CommentEntry, CommentEntryAuthor, CommentEntryBody, CommentEntryHeader, CommentEntryTime, CommentMargin, CommentMarginItem, CommentMarker.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftCommentRecipe {
  static const String recipeName = 'comment';
  static const List<String> slotNames = [
    'margin',
    'marginItem',
    'card',
    'cardTrigger',
    'cardQuote',
    'cardMeta',
    'entry',
    'entryHeader',
    'entryAuthor',
    'entryTime',
    'entryBody',
    'marker',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('clamp', ['true', 'false'], null, true),
  ];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftCommentRecipeStyle resolve({
    bool? clamp,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([clamp?.toString()], states, tokens);
    return RaftCommentRecipeStyle(
      margin: s[0],
      marginItem: s[1],
      card: s[2],
      cardTrigger: s[3],
      cardQuote: s[4],
      cardMeta: s[5],
      entry: s[6],
      entryHeader: s[7],
      entryAuthor: s[8],
      entryTime: s[9],
      entryBody: s[10],
      marker: s[11],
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
    [2511, 2188],
    [697, 1919, 2722, 1186, 1184, 1185, 2211, 1181],
    [
      2511,
      1442,
      2188,
      1446,
      1508,
      2539,
      951,
      965,
      2339,
      923,
      2679,
      2577,
      2322,
      1163,
      1164,
      1169,
      1178,
    ],
    [697, 167, 2819, 1008, 2539, 952, 945, 2335, 1842, 702, 2322, 1481],
    [2622],
    [
      1442,
      2188,
      1926,
      1506,
      1498,
      2670,
      2681,
      476,
      473,
      672,
      668,
      667,
      677,
      679,
      670,
      680,
      674,
      678,
      676,
      675,
    ],
    [1442, 2188, 1446, 1506, 643],
    [1442, 2188, 1926, 1507, 78],
    [2188, 2754, 2704, 1491, 2679],
    [2579, 2801, 1496, 2697, 2639, 2681],
    [2806, 2565, 2669, 2679, 2566],
    [
      2511,
      1908,
      1710,
      2579,
      1926,
      1506,
      769,
      2801,
      2538,
      951,
      965,
      2488,
      2448,
      2366,
      1496,
      2697,
      1491,
      2639,
      2679,
      923,
      1008,
      1850,
      704,
      1163,
      1164,
      1161,
      1171,
      1170,
      1318,
      1319,
      1315,
      1323,
      1322,
      2322,
      1481,
      729,
      716,
      722,
    ],
    [2806, 2565, 2669, 2679, 2566, 1956],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 12, 11],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
  ];
}
