// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `filterChip`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftFilterChipRecipe].
class RaftFilterChipRecipeStyle {
  const RaftFilterChipRecipeStyle({
    required this.root,
    required this.label,
    required this.remove,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `label`.
  final RaftSlotStyle label;

  /// Slot `remove`.
  final RaftSlotStyle remove;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'label': label,
    'remove': remove,
  };
}

/// raft-ui recipe `filterChip` (`dist/components/filter-chip/filter-chip.mjs`, index.mjs:29977).
///
/// Used by: FilterChip, FilterChipLabel, FilterChipRemove.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftFilterChipRecipe {
  static const String recipeName = 'filterChip';
  static const List<String> slotNames = ['root', 'label', 'remove'];
  static const List<RaftRecipeAxis> axes = [];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftFilterChipRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftFilterChipRecipeStyle(root: s[0], label: s[1], remove: s[2]);
  }

  /// Resolve by raw tailwind-variants props (`{'size': 'md'}`); for tooling and tests.
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [
      1908,
      1728,
      2188,
      2578,
      1926,
      1507,
      2540,
      919,
      2429,
      2373,
      1498,
      2673,
      1499,
      2679,
      345,
      349,
      327,
      331,
    ],
    [2188, 2754],
    [
      1908,
      2579,
      1926,
      1931,
      2322,
      2548,
      2681,
      1841,
      702,
      1463,
      1464,
      353,
      2511,
      2601,
      729,
      735,
      2393,
      2396,
      2397,
    ],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2],
  ];
}
