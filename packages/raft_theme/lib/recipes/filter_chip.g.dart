// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `filterChip`.
// ignore_for_file: type=lint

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

/// raft-ui recipe `filterChip` (`dist/components/filter-chip/filter-chip.mjs`, index.mjs:29218).
///
/// Used by: FilterChip, FilterChipLabel, FilterChipRemove.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftFilterChipRecipe {
  static const String recipeName = 'filterChip';
  static const List<String> slotNames = ['root', 'label', 'remove'];
  static const List<RaftRecipeAxis> axes = [];

  static RaftFilterChipRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return RaftFilterChipRecipeStyle(root: s[0], label: s[1], remove: s[2]);
  }

  /// Resolve by raw tailwind-variants props (`{'size': 'md'}`); for tooling and tests.
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [for (final a in axes) props[a.name]],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return {for (var i = 0; i < slotNames.length; i++) slotNames[i]: s[i]};
  }

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [
      1879,
      1690,
      2084,
      2163,
      2548,
      1897,
      1490,
      2513,
      908,
      2404,
      2348,
      1481,
      2641,
      1482,
      2648,
      340,
      344,
      322,
      326,
    ],
    [2163, 2731],
    [
      1879,
      2549,
      1897,
      1902,
      2297,
      2725,
      2521,
      2650,
      1817,
      697,
      1446,
      1447,
      347,
      2484,
      2570,
      723,
      729,
      2368,
      2371,
      2372,
    ],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2],
  ];
}
