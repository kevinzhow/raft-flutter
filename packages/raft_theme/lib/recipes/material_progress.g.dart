// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `materialProgress`.
// ignore_for_file: type=lint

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

/// raft-ui recipe `materialProgress` (`dist/components/pull-to-refresh/pull-to-refresh-material-progress.mjs`, index.mjs:29957).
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

  static RaftMaterialProgressRecipeStyle resolve({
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
    [2559, 2549, 2303, 2660],
    [2726, 1390, 1400, 2185, 2281, 1175],
    [1414, 2596, 688],
    [1413],
    [1414, 2596, 689],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4],
  ];
}
