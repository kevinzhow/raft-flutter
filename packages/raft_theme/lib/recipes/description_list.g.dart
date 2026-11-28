// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `descriptionList`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `direction` axis of `descriptionList` (default `vertical`).
enum RaftDescriptionListRecipeDirection {
  vertical('vertical'),
  horizontal('horizontal'),
  inline('inline');

  const RaftDescriptionListRecipeDirection(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftDescriptionListRecipe].
class RaftDescriptionListRecipeStyle {
  const RaftDescriptionListRecipeStyle({
    required this.root,
    required this.item,
    required this.term,
    required this.details,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `item`.
  final RaftSlotStyle item;

  /// Slot `term`.
  final RaftSlotStyle term;

  /// Slot `details`.
  final RaftSlotStyle details;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'item': item,
    'term': term,
    'details': details,
  };
}

/// raft-ui recipe `descriptionList` (`dist/components/description-list/description-list.mjs`, index.mjs:11779).
///
/// Used by: DescriptionDetails, DescriptionItem, DescriptionList, DescriptionTerm.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftDescriptionListRecipe {
  static const String recipeName = 'descriptionList';
  static const List<String> slotNames = ['root', 'item', 'term', 'details'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis(
      'direction',
      ['vertical', 'horizontal', 'inline'],
      'vertical',
      false,
    ),
  ];

  static RaftDescriptionListRecipeStyle resolve({
    RaftDescriptionListRecipeDirection? direction,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [direction?.css],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return RaftDescriptionListRecipeStyle(
      root: s[0],
      item: s[1],
      term: s[2],
      details: s[3],
    );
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
    [1939],
    [247],
    [1425, 1897, 90, 2026, 1490, 1481, 2647, 1478, 2650],
    [1939, 1425, 2153, 2163, 1433, 1897, 1490, 1481, 2637, 2648],
    [
      1939,
      2775,
      1514,
      1896,
      374,
      375,
      373,
      96,
      278,
      277,
      279,
      281,
      275,
      276,
      1523,
      1507,
      1510,
      274,
    ],
    [
      1939,
      1425,
      1433,
      1896,
      1508,
      1512,
      97,
      101,
      99,
      98,
      100,
      275,
      267,
      280,
      270,
      271,
      269,
      268,
      272,
      273,
    ],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3],
    [4, 1, 2, 3],
    [5, 1, 2, 3],
  ];
}
