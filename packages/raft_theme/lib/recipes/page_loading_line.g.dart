// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `pageLoadingLine`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftPageLoadingLineRecipe].
class RaftPageLoadingLineRecipeStyle {
  const RaftPageLoadingLineRecipeStyle({
    required this.root,
    required this.fill,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `fill`.
  final RaftSlotStyle fill;

  Map<String, RaftSlotStyle> get slots => {'root': root, 'fill': fill};
}

/// raft-ui recipe `pageLoadingLine` (`dist/components/page-loading-line/page-loading-line.mjs`, index.mjs:31487).
///
/// Used by: PageLoadingLine.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftPageLoadingLineRecipe {
  static const String recipeName = 'pageLoadingLine';
  static const List<String> slotNames = ['root', 'fill'];
  static const List<RaftRecipeAxis> axes = [];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftPageLoadingLineRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftPageLoadingLineRecipeStyle(root: s[0], fill: s[1]);
  }

  /// Resolve by raw tailwind-variants props (`{'size': 'md'}`); for tooling and tests.
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [2418, 697, 1919, 165, 1697, 2749, 1406, 1415, 2211, 1245],
    [949, 1730, 918, 2748, 1406, 1416, 2211],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1],
  ];
}
