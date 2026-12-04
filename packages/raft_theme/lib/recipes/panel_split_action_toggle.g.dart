// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `panelSplitActionToggle`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftPanelSplitActionToggleRecipe].
class RaftPanelSplitActionToggleRecipeStyle {
  const RaftPanelSplitActionToggleRecipeStyle({required this.base});

  /// Slot `base`.
  final RaftSlotStyle base;

  Map<String, RaftSlotStyle> get slots => {'base': base};
}

/// raft-ui recipe `panelSplitActionToggle` (`dist/components/panel/panel-split-action.recipe.mjs`, index.mjs:28451).
///
/// Used by: PanelSplitActionToggle.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftPanelSplitActionToggleRecipe {
  static const String recipeName = 'panelSplitActionToggle';
  static const List<String> slotNames = ['base'];
  static const List<RaftRecipeAxis> axes = [];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftPanelSplitActionToggleRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftPanelSplitActionToggleRecipeStyle(base: s[0]);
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
      2511,
      1908,
      2794,
      2579,
      1926,
      1931,
      2328,
      1498,
      2639,
      2563,
      2322,
      345,
      349,
      1680,
      2186,
      2530,
      953,
      975,
      2488,
      2477,
      2154,
      729,
      710,
      2679,
      1481,
      350,
      543,
      1223,
      1226,
      1507,
      2673,
      1491,
      1217,
      1225,
      1222,
      1329,
      1328,
      1334,
      1332,
      1333,
      1326,
      2417,
      2542,
      736,
      1484,
      804,
      1335,
      890,
      1638,
      1841,
      702,
    ],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0],
  ];
}
