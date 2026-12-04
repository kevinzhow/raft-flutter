// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `descriptionList`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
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

/// raft-ui recipe `descriptionList` (`dist/components/description-list/description-list.mjs`, index.mjs:12567).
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

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftDescriptionListRecipeStyle resolve({
    RaftDescriptionListRecipeDirection? direction,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([direction?.css], states, tokens);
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
  }) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [1962],
    [254],
    [1442, 1926, 90, 2052, 1507, 1498, 2678, 1495, 2681],
    [1962, 1442, 2174, 2188, 1450, 1926, 1507, 1498, 2669, 2679],
    [
      1962,
      2797,
      1532,
      1925,
      379,
      380,
      378,
      96,
      286,
      285,
      287,
      289,
      283,
      284,
      1541,
      1525,
      1528,
      282,
    ],
    [
      1962,
      1442,
      1450,
      1925,
      1526,
      1530,
      97,
      101,
      99,
      98,
      100,
      283,
      275,
      288,
      278,
      279,
      277,
      276,
      280,
      281,
    ],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3],
    [4, 1, 2, 3],
    [5, 1, 2, 3],
  ];
}
