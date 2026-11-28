// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `meter`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `size` axis of `meter` (default `md`).
enum RaftMeterRecipeSize {
  sm('sm'),
  md('md');

  const RaftMeterRecipeSize(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftMeterRecipe].
class RaftMeterRecipeStyle {
  const RaftMeterRecipeStyle({
    required this.root,
    required this.header,
    required this.label,
    required this.value,
    required this.track,
    required this.indicator,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `header`.
  final RaftSlotStyle header;

  /// Slot `label`.
  final RaftSlotStyle label;

  /// Slot `value`.
  final RaftSlotStyle value;

  /// Slot `track`.
  final RaftSlotStyle track;

  /// Slot `indicator`.
  final RaftSlotStyle indicator;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'header': header,
    'label': label,
    'value': value,
    'track': track,
    'indicator': indicator,
  };
}

/// raft-ui recipe `meter` (`dist/components/meter/meter.mjs`, index.mjs:29109).
///
/// Used by: Meter, MeterHeader, MeterIndicator, MeterLabel, MeterTrack, MeterValue.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftMeterRecipe {
  static const String recipeName = 'meter';
  static const List<String> slotNames = [
    'root',
    'header',
    'label',
    'value',
    'track',
    'indicator',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('warning', ['true', 'false'], 'false', false),
    RaftRecipeAxis('size', ['sm', 'md'], 'md', false),
  ];

  static RaftMeterRecipeStyle resolve({
    bool? warning,
    RaftMeterRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [warning?.toString(), size?.css],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return RaftMeterRecipeStyle(
      root: s[0],
      header: s[1],
      label: s[2],
      value: s[3],
      track: s[4],
      indicator: s[5],
    );
  }

  /// Resolve by raw tailwind-variants props (`{'size': 'md'}`); for tooling and tests.
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [for (final a in axes) props[a.name]],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return {for (var i = 0; i < slotNames.length; i++) slotNames[i]: s[i]};
  }

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [1644, 1514, 2775, 2163, 1490, 1481, 560, 562],
    [1425, 2163, 1433, 1896, 1901, 1506, 1510],
    [2163, 2731, 2647, 1482, 2648],
    [2549, 2668, 2606, 2647, 2614],
    [2484, 2775, 2302, 874, 1679, 1564, 2521],
    [938, 1707, 875, 2723, 1391, 1400, 2509, 1885, 1888],
    [1644, 1514, 2775, 2163, 1490, 559, 561, 1481],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5],
    [0, 1, 2, 3, 4, 5],
    [6, 1, 2, 3, 4, 5],
    [6, 1, 2, 3, 4, 5],
  ];
}
