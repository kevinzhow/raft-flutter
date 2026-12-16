// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `composerDropOverlay`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftComposerDropOverlayRecipe].
class RaftComposerDropOverlayRecipeStyle {
  const RaftComposerDropOverlayRecipeStyle({
    required this.dropOverlay, required this.dropOverlayLabel, required this.dropOverlayIconCluster,
    required this.dropOverlayIcon});
  final RaftSlotStyle dropOverlay, dropOverlayLabel, dropOverlayIconCluster, dropOverlayIcon;
  Map<String, RaftSlotStyle> get slots => {
    'dropOverlay': dropOverlay, 'dropOverlayLabel': dropOverlayLabel,
    'dropOverlayIconCluster': dropOverlayIconCluster, 'dropOverlayIcon': dropOverlayIcon};
}

/// raft-ui recipe `composerDropOverlay` (`dist/components/composer/composer-drop-overlay.recipe.mjs`, index.mjs:18499).
///
/// Used by: ComposerDropOverlay, ComposerDropOverlayLabel, ComposerDropOverlayPrompt.
abstract final class RaftComposerDropOverlayRecipe {
  static const String recipeName = 'composerDropOverlay';
  static const List<String> slotNames = [
    'dropOverlay', 'dropOverlayLabel', 'dropOverlayIconCluster', 'dropOverlayIcon'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftComposerDropOverlayRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftComposerDropOverlayRecipeStyle(
      dropOverlay: s[0], dropOverlayLabel: s[1], dropOverlayIconCluster: s[2], dropOverlayIcon: s[3]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [729, 2025, 2990, 1518, 2045, 2050, 2695, 1001, 1005, 1014, 969, 939],
    [1518, 1523, 2045, 1000, 2475, 2836, 1588, 1575, 2833, 1576, 2843],
    [2665, 1518, 2045, 2050, 1789, 2940],
    [2696, 2478, 969, 2737, 2677, 2680, 503],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3],
  ];
}
