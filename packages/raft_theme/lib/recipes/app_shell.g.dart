// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `appShell`.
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

/// raft-ui recipe `appShell` (`dist/components/app-shell/app-shell.mjs`, index.mjs:21786).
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
    [1518, 2288, 2970, 2466, 2197, 2117, 2127, 1575, 612, 2738, 968, 2843],
    [1925, 1822, 2741, 1523, 2188],
    [1925, 2288, 2741, 1523, 2188],
    [1518, 2288, 2310, 1519, 1523],
    [1925, 2288, 2310, 1523, 2188],
    [729, 2025, 2986, 1518, 2288, 2310],
    [1518, 2288, 2310, 1519, 1523, 2665],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5], [0, 1, 2, 6, 4, 5],
  ];
}
