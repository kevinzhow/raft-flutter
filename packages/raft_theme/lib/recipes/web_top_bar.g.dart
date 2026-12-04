// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `webTopBar`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftWebTopBarRecipe].
class RaftWebTopBarRecipeStyle {
  const RaftWebTopBarRecipeStyle({
    required this.root,
    required this.start,
    required this.center,
    required this.end,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `start`.
  final RaftSlotStyle start;

  /// Slot `center`.
  final RaftSlotStyle center;

  /// Slot `end`.
  final RaftSlotStyle end;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'start': start,
    'center': center,
    'end': end,
  };
}

/// raft-ui recipe `webTopBar` (`dist/components/web-top-bar/web-top-bar.recipe.mjs`, index.mjs:31408).
///
/// Used by: WebTopBarCenter, WebTopBarEnd, WebTopBarRoot, WebTopBarStart.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftWebTopBarRecipe {
  static const String recipeName = 'webTopBar';
  static const List<String> slotNames = ['root', 'start', 'center', 'end'];
  static const List<RaftRecipeAxis> axes = [];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftWebTopBarRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftWebTopBarRecipeStyle(
      root: s[0],
      start: s[1],
      center: s[2],
      end: s[3],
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
    [1532, 1536, 1926, 1721, 2579, 954, 966, 925, 2685, 1500],
    [1442, 1926, 1935, 2367, 2449, 618],
    [1442, 2193, 1926, 1931],
    [1442, 1926, 1932, 2447, 2368, 269],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3],
  ];
}
