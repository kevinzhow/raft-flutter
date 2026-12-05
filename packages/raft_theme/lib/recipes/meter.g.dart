// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `meter`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `size` axis of `meter` (default `md`); `css` is the value as written in the raft-ui source.
enum RaftMeterRecipeSize {
  sm('sm'), md('md');
  const RaftMeterRecipeSize(this.css); final String css;
}

/// Resolved slots of [RaftMeterRecipe].
class RaftMeterRecipeStyle {
  const RaftMeterRecipeStyle({
    required this.root, required this.header, required this.label, required this.value, required this.track,
    required this.indicator});
  final RaftSlotStyle root, header, label, value, track, indicator;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'header': header, 'label': label, 'value': value, 'track': track, 'indicator': indicator};
}

/// raft-ui recipe `meter` (`dist/components/meter/meter.mjs`, index.mjs:29868).
///
/// Used by: Meter, MeterHeader, MeterIndicator, MeterLabel, MeterTrack, MeterValue.
abstract final class RaftMeterRecipe {
  static const String recipeName = 'meter';
  static const List<String> slotNames = ['root', 'header', 'label', 'value', 'track', 'indicator'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('warning', ['true', 'false'], 'false', false),
    RaftRecipeAxis('size', ['sm', 'md'], 'md', false)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftMeterRecipeStyle resolve({
    bool? warning, RaftMeterRecipeSize? size, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([warning?.toString(), size?.css], states, tokens);
    return RaftMeterRecipeStyle(
      root: s[0], header: s[1], label: s[2], value: s[3], track: s[4], indicator: s[5]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1665, 1532, 2797, 2188, 1507, 1498, 564, 566],
    [1442, 2188, 1450, 1925, 1930, 1524, 1528],
    [2188, 2754, 2678, 1499, 2679],
    [2579, 2699, 2639, 2678, 2647],
    [2511, 2797, 2327, 885, 1702, 1583, 2548],
    [949, 1730, 886, 2747, 1406, 1416, 2536, 1914, 1917],
    [1665, 1532, 2797, 2188, 1507, 563, 565, 1498],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5], [0, 1, 2, 3, 4, 5], [6, 1, 2, 3, 4, 5], [6, 1, 2, 3, 4, 5],
  ];
}
