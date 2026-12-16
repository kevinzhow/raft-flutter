// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `paneDropOverlay`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftPaneDropOverlayRecipe].
class RaftPaneDropOverlayRecipeStyle {
  const RaftPaneDropOverlayRecipeStyle({
    required this.root, required this.place, required this.words, required this.chip});
  final RaftSlotStyle root, place, words, chip;
  Map<String, RaftSlotStyle> get slots => {'root': root, 'place': place, 'words': words, 'chip': chip};
}

/// raft-ui recipe `paneDropOverlay` (`dist/components/pane-drop-overlay/pane-drop-overlay.recipe.mjs`, index.mjs:34992).
///
/// Used by: PaneDropOverlay.
abstract final class RaftPaneDropOverlayRecipe {
  static const String recipeName = 'paneDropOverlay';
  static const List<String> slotNames = ['root', 'place', 'words', 'chip'];
  static const List<RaftRecipeAxis> axes = [RaftRecipeAxis('portal', ['true', 'false'], null, true)];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftPaneDropOverlayRecipeStyle resolve({
    bool? portal, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([portal?.toString()], states, tokens);
    return RaftPaneDropOverlayRecipeStyle(root: s[0], place: s[1], words: s[2], chip: s[3]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2569, 2906, 1480, 1490, 729],
    [729, 2026, 2778, 2696, 953],
    [729, 2025, 1518, 2045, 2050, 2478],
    [2696, 2631, 2643, 2833, 1572, 972, 2850, 2736, 2723],
    [2569, 2906, 1480, 1490, 1517, 2989],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3], [4, 1, 2, 3], [0, 1, 2, 3],
  ];
}
