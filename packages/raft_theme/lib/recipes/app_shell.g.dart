// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `appShell`.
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

/// raft-ui recipe `appShell` (`dist/components/app-shell/app-shell.mjs`, index.mjs:21388).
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
    [1442, 2166, 2797, 2328, 2073, 1998, 2008, 1498, 580, 613, 922, 2679],
    [1832, 1730, 2579, 1446, 2064],
    [1832, 2166, 2579, 1446, 2064],
    [1442, 2166, 2188, 1443, 1446],
    [1832, 2166, 2188, 1446, 2064],
    [697, 1910, 2812, 1442, 2166, 2188],
    [1442, 2166, 2188, 1443, 1446, 2511],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5], [0, 1, 2, 6, 4, 5],
  ];
}
