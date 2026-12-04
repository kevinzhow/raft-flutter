// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `materialProgress`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftMaterialProgressRecipe].
class RaftMaterialProgressRecipeStyle {
  const RaftMaterialProgressRecipeStyle({
    required this.root,
    required this.determinate,
    required this.arc,
    required this.arrow,
    required this.indeterminate,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `determinate`.
  final RaftSlotStyle determinate;

  /// Slot `arc`.
  final RaftSlotStyle arc;

  /// Slot `arrow`.
  final RaftSlotStyle arrow;

  /// Slot `indeterminate`.
  final RaftSlotStyle indeterminate;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'determinate': determinate,
    'arc': arc,
    'arrow': arrow,
    'indeterminate': indeterminate,
  };
}

/// raft-ui recipe `materialProgress` (`dist/components/pull-to-refresh/pull-to-refresh-material-progress.mjs`, index.mjs:30716).
///
/// Used by: PullToRefreshIndicator.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftMaterialProgressRecipe {
  static const String recipeName = 'materialProgress';
  static const List<String> slotNames = [
    'root',
    'determinate',
    'arc',
    'arrow',
    'indeterminate',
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

  static RaftMaterialProgressRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftMaterialProgressRecipeStyle(
      root: s[0],
      determinate: s[1],
      arc: s[2],
      arrow: s[3],
      indeterminate: s[4],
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
    [2590, 2579, 2328, 2691],
    [2749, 1405, 1416, 2211, 2306, 1187],
    [1430, 2629, 694],
    [1429],
    [1430, 2629, 695],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4],
  ];
}
