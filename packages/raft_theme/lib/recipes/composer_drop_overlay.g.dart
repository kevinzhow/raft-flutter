// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `composerDropOverlay`.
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

/// raft-ui recipe `composerDropOverlay` (`dist/components/composer/composer-drop-overlay.recipe.mjs`, index.mjs:18504).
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
    [733, 2029, 2997, 1522, 2049, 2054, 2702, 1005, 1009, 1018, 973, 943],
    [1522, 1527, 2049, 1004, 2479, 2843, 1592, 1579, 2840, 1580, 2850],
    [2672, 1522, 2049, 2054, 1793, 2947],
    [2703, 2482, 973, 2744, 2684, 2687, 505],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3],
  ];
}
