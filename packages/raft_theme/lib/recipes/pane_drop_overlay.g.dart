// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `paneDropOverlay`.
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

/// raft-ui recipe `paneDropOverlay` (`dist/components/pane-drop-overlay/pane-drop-overlay.recipe.mjs`, index.mjs:34997).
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
    [2573, 2913, 1484, 1494, 733],
    [733, 2030, 2785, 2703, 957],
    [733, 2029, 1522, 2049, 2054, 2482],
    [2703, 2638, 2650, 2840, 1576, 976, 2857, 2743, 2730],
    [2573, 2913, 1484, 1494, 1521, 2996],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3], [4, 1, 2, 3], [0, 1, 2, 3],
  ];
}
