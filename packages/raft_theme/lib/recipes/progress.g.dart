// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `progress`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `variant` axis of `progress` (default `primary`); `css` is the value as written in the raft-ui source.
enum RaftProgressRecipeVariant {
    primary('primary'), information('information'), accent('accent'), success('success'), warning('warning'),
    danger('danger');
  const RaftProgressRecipeVariant(this.css); final String css;
}

/// `size` axis of `progress` (default `md`); `css` is the value as written in the raft-ui source.
enum RaftProgressRecipeSize {
  sm('sm'), md('md'), lg('lg');
  const RaftProgressRecipeSize(this.css); final String css;
}

/// Resolved slots of [RaftProgressRecipe].
class RaftProgressRecipeStyle {
  const RaftProgressRecipeStyle({
    required this.root, required this.header, required this.label, required this.value, required this.track,
    required this.indicator});
  final RaftSlotStyle root, header, label, value, track, indicator;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'header': header, 'label': label, 'value': value, 'track': track, 'indicator': indicator};
}

/// raft-ui recipe `progress` (`dist/components/progress/progress.mjs`, index.mjs:16326).
///
/// Used by: Progress, ProgressHeader, ProgressIndicator, ProgressLabel, ProgressTrack, ProgressValue.
abstract final class RaftProgressRecipe {
  static const String recipeName = 'progress';
  static const List<String> slotNames = ['root', 'header', 'label', 'value', 'track', 'indicator'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('variant', ['primary', 'information', 'accent', 'success', 'warning', 'danger'], 'primary', false),
    RaftRecipeAxis('size', ['sm', 'md', 'lg'], 'md', false)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftProgressRecipeStyle resolve({
    RaftProgressRecipeVariant? variant, RaftProgressRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([variant?.css, size?.css], states, tokens);
    return RaftProgressRecipeStyle(
      root: s[0], header: s[1], label: s[2], value: s[3], track: s[4], indicator: s[5]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [..._classPrefix0, 573],
    [1442, 2188, 1926, 1930, 1510],
    [2188, 2754, 2678, 1499, 2679],
    [2579, 2639, 1496, 2697, 2681],
    [2511, 2797, 2327, 889, 1702, 1584, 1575, 2548],
    [949, 1730, 888, 2747, 1406, 1416, 1282, 1046, 1286, 1284, 1283, 2536, 1914, 1917],
    [..._classPrefix0, 574],
    [..._classPrefix0, 575],
    [..._classPrefix0, 571],
  ];
  static const List<int> _classPrefix0 = [1668, 1532, 2797, 2188, 1507, 576, 577, 1498, 1207];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5], [0, 1, 2, 3, 4, 5], [0, 1, 2, 3, 4, 5], [0, 1, 2, 3, 4, 5], [0, 1, 2, 3, 4, 5],
    [0, 1, 2, 3, 4, 5], [0, 1, 2, 3, 4, 5], [0, 1, 2, 3, 4, 5], [0, 1, 2, 3, 4, 5], [6, 1, 2, 3, 4, 5],
    [6, 1, 2, 3, 4, 5], [6, 1, 2, 3, 4, 5], [7, 1, 2, 3, 4, 5], [7, 1, 2, 3, 4, 5], [7, 1, 2, 3, 4, 5],
    [8, 1, 2, 3, 4, 5], [8, 1, 2, 3, 4, 5], [8, 1, 2, 3, 4, 5],
  ];
}
