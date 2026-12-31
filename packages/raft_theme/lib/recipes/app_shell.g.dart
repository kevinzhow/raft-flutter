// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `appShell`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftAppShellRecipe].
class RaftAppShellRecipeStyle {
  const RaftAppShellRecipeStyle({
    required this.root, required this.railSlot, required this.sidebarSlot, required this.mainSlot,
    required this.panelSlot, required this.overlaySlot});
  final RaftSlotStyle root, railSlot, sidebarSlot, mainSlot, panelSlot, overlaySlot;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'railSlot': railSlot, 'sidebarSlot': sidebarSlot, 'mainSlot': mainSlot,
    'panelSlot': panelSlot, 'overlaySlot': overlaySlot};
}

/// raft-ui recipe `appShell` (`dist/components/app-shell/app-shell.mjs`, index.mjs:21791).
///
/// Used by: AppShellMainSlot, AppShellOverlaySlot, AppShellPanelSlot, AppShellRailSlot, AppShellRoot, AppShellSidebarSlot.
abstract final class RaftAppShellRecipe {
  static const String recipeName = 'appShell';
  static const List<String> slotNames = [
    'root', 'railSlot', 'sidebarSlot', 'mainSlot', 'panelSlot', 'overlaySlot'
  ];
  static const List<RaftRecipeAxis> axes = [RaftRecipeAxis('overlay', ['false', 'true'], 'false', false)];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftAppShellRecipeStyle resolve({
    bool? overlay, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([overlay?.toString()], states, tokens);
    return RaftAppShellRecipeStyle(
      root: s[0], railSlot: s[1], sidebarSlot: s[2], mainSlot: s[3], panelSlot: s[4], overlaySlot: s[5]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1522, 2292, 2977, 2470, 2201, 2121, 2131, 1579, 614, 2745, 972, 2850],
    [1929, 1826, 2748, 1527, 2192],
    [1929, 2292, 2748, 1527, 2192],
    [1522, 2292, 2314, 1523, 1527],
    [1929, 2292, 2314, 1527, 2192],
    [733, 2029, 2993, 1522, 2292, 2314],
    [1522, 2292, 2314, 1523, 1527, 2672],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5], [0, 1, 2, 6, 4, 5],
  ];
}
