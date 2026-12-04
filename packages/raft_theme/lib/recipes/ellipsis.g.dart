// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `ellipsis`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftEllipsisRecipe].
class RaftEllipsisRecipeStyle {
  const RaftEllipsisRecipeStyle({
    required this.root,
    required this.text,
    required this.content,
    required this.spacer,
    required this.after,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `text`.
  final RaftSlotStyle text;

  /// Slot `content`.
  final RaftSlotStyle content;

  /// Slot `spacer`.
  final RaftSlotStyle spacer;

  /// Slot `after`.
  final RaftSlotStyle after;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'text': text,
    'content': content,
    'spacer': spacer,
    'after': after,
  };
}

/// raft-ui recipe `ellipsis` (`dist/components/ellipsis/ellipsis.mjs`, index.mjs:29550).
///
/// Used by: Ellipsis.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftEllipsisRecipe {
  static const String recipeName = 'ellipsis';
  static const List<String> slotNames = [
    'root',
    'text',
    'content',
    'spacer',
    'after',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('multiline', ['true', 'false'], null, true),
    RaftRecipeAxis('expanded', ['true', 'false'], null, true),
    RaftRecipeAxis('clickable', ['true', 'false'], null, true),
  ];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftEllipsisRecipeStyle resolve({
    bool? multiline,
    bool? expanded,
    bool? clickable,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots(
      [multiline?.toString(), expanded?.toString(), clickable?.toString()],
      states,
      tokens,
    );
    return RaftEllipsisRecipeStyle(
      root: s[0],
      text: s[1],
      content: s[2],
      spacer: s[3],
      after: s[4],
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
    [1653, 2188, 2046, 1908, 1925, 1520, 767],
    [2188, 2754, 2444, 2445],
    [],
    [1452, 1720, 2766, 1275, 1614],
    [1275, 1614, 2579],
    [2188, 1008, 2754, 2444, 2445],
    [2188, 2805, 2800],
    [2188, 1008, 2805, 2800],
    [1653, 2188, 2046, 1442],
    [2188, 1443, 2806, 1954, 2443],
    [1275, 1614, 1452, 990, 2446],
    [2188, 1443, 2806, 1008, 1954, 2443],
    [2188, 1443, 2806, 1958],
    [2188, 1443, 2806, 1008, 1958],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4],
    [0, 5, 2, 3, 4],
    [0, 1, 2, 3, 4],
    [0, 6, 2, 3, 4],
    [0, 7, 2, 3, 4],
    [0, 6, 2, 3, 4],
    [0, 1, 2, 3, 4],
    [0, 5, 2, 3, 4],
    [0, 1, 2, 3, 4],
    [8, 9, 2, 3, 10],
    [8, 11, 2, 3, 10],
    [8, 9, 2, 3, 10],
    [8, 12, 2, 3, 10],
    [8, 13, 2, 3, 10],
    [8, 12, 2, 3, 10],
    [8, 9, 2, 3, 10],
    [8, 11, 2, 3, 10],
    [8, 9, 2, 3, 10],
    [0, 1, 2, 3, 4],
    [0, 5, 2, 3, 4],
    [0, 1, 2, 3, 4],
    [0, 6, 2, 3, 4],
    [0, 7, 2, 3, 4],
    [0, 6, 2, 3, 4],
    [0, 1, 2, 3, 4],
    [0, 5, 2, 3, 4],
    [0, 1, 2, 3, 4],
  ];
}
