// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `panelTitleTrigger`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftPanelTitleTriggerRecipe].
class RaftPanelTitleTriggerRecipeStyle {
  const RaftPanelTitleTriggerRecipeStyle({required this.base});

  /// Slot `base`.
  final RaftSlotStyle base;

  Map<String, RaftSlotStyle> get slots => {'base': base};
}

/// raft-ui recipe `panelTitleTrigger` (`dist/components/panel/panel-title-trigger.recipe.mjs`, index.mjs:27763).
///
/// Used by: PanelTitleTrigger.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftPanelTitleTriggerRecipe {
  static const String recipeName = 'panelTitleTrigger';
  static const List<String> slotNames = ['base'];
  static const List<RaftRecipeAxis> axes = [];

  static RaftPanelTitleTriggerRecipeStyle resolve({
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
    return RaftPanelTitleTriggerRecipeStyle(base: s[0]);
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
      1897,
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
      2503,
      964,
      934,
      2463,
      723,
      705,
      2648,
      1817,
      697,
      1464,
      541,
      2779,
      1384,
      1388,
      1474,
      1373,
      1387,
      1380,
      789,
      788,
      792,
      790,
      791,
      787,
      2020,
      2163,
      2548,
      1906,
      1489,
      2659,
      591,
      2065,
      941,
      2447,
      2115,
      168,
      1978,
      1970,
      1969,
      1301,
      347,
      356,
    ],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0],
  ];
}
