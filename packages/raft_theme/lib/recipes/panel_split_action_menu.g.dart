// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `panelSplitActionMenu`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftPanelSplitActionMenuRecipe].
class RaftPanelSplitActionMenuRecipeStyle {
  const RaftPanelSplitActionMenuRecipeStyle({required this.base});

  /// Slot `base`.
  final RaftSlotStyle base;

  Map<String, RaftSlotStyle> get slots => {'base': base};
}

/// raft-ui recipe `panelSplitActionMenu` (`dist/components/panel/panel-split-action.recipe.mjs`, index.mjs:28455).
///
/// Used by: PanelSplitActionMenu.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftPanelSplitActionMenuRecipe {
  static const String recipeName = 'panelSplitActionMenu';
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

  static RaftPanelSplitActionMenuRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftPanelSplitActionMenuRecipeStyle(base: s[0]);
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
      2530,
      953,
      975,
      2488,
      2154,
      729,
      710,
      2679,
      1481,
      543,
      2801,
      1400,
      1404,
      1507,
      2673,
      1491,
      1389,
      1403,
      1396,
      800,
      799,
      803,
      801,
      802,
      798,
      2417,
      2188,
      2546,
      2473,
      2779,
      2161,
      2150,
      2114,
      762,
      743,
      2089,
      1484,
      656,
      655,
      891,
      1638,
      1841,
      702,
      1317,
      354,
    ],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0],
  ];
}
