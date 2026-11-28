// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `panelSplitActionToggle`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftPanelSplitActionToggleRecipe].
class RaftPanelSplitActionToggleRecipeStyle {
  const RaftPanelSplitActionToggleRecipeStyle({required this.base});

  /// Slot `base`.
  final RaftSlotStyle base;

  Map<String, RaftSlotStyle> get slots => {'base': base};
}

/// raft-ui recipe `panelSplitActionToggle` (`dist/components/panel/panel-split-action.recipe.mjs`, index.mjs:27694).
///
/// Used by: PanelSplitActionToggle.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftPanelSplitActionToggleRecipe {
  static const String recipeName = 'panelSplitActionToggle';
  static const List<String> slotNames = ['base'];
  static const List<RaftRecipeAxis> axes = [];

  static RaftPanelSplitActionToggleRecipeStyle resolve({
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
    return RaftPanelSplitActionToggleRecipeStyle(base: s[0]);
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
      2484,
      1879,
      2773,
      2549,
      1897,
      1902,
      2303,
      1481,
      2606,
      2533,
      2297,
      2724,
      1389,
      340,
      344,
      1659,
      2161,
      2503,
      942,
      964,
      2463,
      2452,
      2117,
      723,
      705,
      2648,
      1464,
      352,
      541,
      1209,
      1212,
      1490,
      2641,
      1474,
      1203,
      1211,
      1208,
      1313,
      1312,
      1318,
      1316,
      1317,
      1310,
      2394,
      2515,
      730,
      1467,
      793,
      1319,
      879,
      1617,
      1817,
      697,
    ],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0],
  ];
}
