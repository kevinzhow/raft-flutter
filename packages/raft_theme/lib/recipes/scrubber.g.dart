// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `scrubber`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftScrubberRecipe].
class RaftScrubberRecipeStyle {
  const RaftScrubberRecipeStyle({
    required this.root, required this.markers, required this.marker, required this.control,
    required this.track, required this.buffered, required this.indicator, required this.thumb});
  final RaftSlotStyle root, markers, marker, control, track, buffered, indicator, thumb;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'markers': markers, 'marker': marker, 'control': control, 'track': track,
    'buffered': buffered, 'indicator': indicator, 'thumb': thumb};
}

/// raft-ui recipe `scrubber` (`dist/components/scrubber/scrubber.recipe.mjs`, index.mjs:35116).
///
/// Used by: Scrubber, ScrubberBuffered, ScrubberControl, ScrubberIndicator, ScrubberMarker, ScrubberMarkers, ScrubberThumb.
abstract final class RaftScrubberRecipe {
  static const String recipeName = 'scrubber';
  static const List<String> slotNames = [
    'root', 'markers', 'marker', 'control', 'track', 'buffered', 'indicator', 'thumb'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftScrubberRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftScrubberRecipeStyle(
      root: s[0], markers: s[1], marker: s[2], control: s[3], track: s[4], buffered: s[5], indicator: s[6],
      thumb: s[7]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2665, 1518, 2970, 2310, 2897, 1523, 2719],
    [2665, 2993, 1793, 2970],
    [729, 2886, 2756, 208, 2689, 2460, 934, 2031, 2035, 810, 766, 742, 772, 2537, 1058, 1558],
    [2665, 1518, 1797, 2970, 2045, 1058, 1281, 766, 782, 755, 772, 2541],
    [2665, 1788, 2970, 2704, 935],
    [2569, 729, 2040, 2070, 2704, 933],
    [2704, 964, 2032, 2035],
    [2993, 2759, 2699, 2460, 985, 2032, 2035, 1924, 1283],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7],
  ];
}
