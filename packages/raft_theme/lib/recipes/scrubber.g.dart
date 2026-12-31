// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `scrubber`.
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

/// raft-ui recipe `scrubber` (`dist/components/scrubber/scrubber.recipe.mjs`, index.mjs:35121).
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
    [2672, 1522, 2977, 2314, 2904, 1527, 2726],
    [2672, 3000, 1797, 2977],
    [733, 2893, 2763, 209, 2696, 2464, 938, 2035, 2039, 814, 770, 746, 776, 2541, 1062, 1562],
    [2672, 1522, 1801, 2977, 2049, 1062, 1285, 770, 786, 759, 776, 2545],
    [2672, 1792, 2977, 2711, 939],
    [2573, 733, 2044, 2074, 2711, 937],
    [2711, 968, 2036, 2039],
    [3000, 2766, 2706, 2464, 989, 2036, 2039, 1928, 1287],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7],
  ];
}
