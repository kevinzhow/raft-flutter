// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `meter`.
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

/// raft-ui recipe `meter` (`dist/components/meter/meter.mjs`, index.mjs:31051).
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
    [1752, 1611, 2970, 2310, 1585, 1575, 591, 593],
    [1518, 2310, 1527, 2044, 2049, 1602, 1606],
    [2310, 2920, 2842, 1576, 2843],
    [2741, 2863, 2802, 2842, 2810],
    [2665, 2970, 2465, 928, 1792, 1663, 2704],
    [997, 1822, 929, 2912, 1482, 1493, 2692, 2032, 2035],
    [1752, 1611, 2970, 2310, 1585, 590, 592, 1575],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5], [0, 1, 2, 3, 4, 5], [6, 1, 2, 3, 4, 5], [6, 1, 2, 3, 4, 5],
  ];
}
