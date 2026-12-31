// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `progress`.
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

/// raft-ui recipe `progress` (`dist/components/progress/progress.mjs`, index.mjs:16728).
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
    [..._classPrefix0, 604],
    [1522, 2314, 2049, 2053, 1592],
    [2314, 2927, 2849, 1580, 2850],
    [2748, 2809, 1577, 2868, 2852],
    [2672, 2977, 2469, 936, 1796, 1668, 1659, 2711],
    [1001, 1826, 935, 2919, 1486, 1497, 1355, 1100, 1359, 1357, 1356, 2699, 2036, 2039],
    [..._classPrefix0, 605],
    [..._classPrefix0, 606],
    [..._classPrefix0, 602],
  ];
  static const List<int> _classPrefix0 = [1759, 1615, 2977, 2314, 1589, 607, 608, 1579, 1273];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5], [0, 1, 2, 3, 4, 5], [0, 1, 2, 3, 4, 5], [0, 1, 2, 3, 4, 5], [0, 1, 2, 3, 4, 5],
    [0, 1, 2, 3, 4, 5], [0, 1, 2, 3, 4, 5], [0, 1, 2, 3, 4, 5], [0, 1, 2, 3, 4, 5], [6, 1, 2, 3, 4, 5],
    [6, 1, 2, 3, 4, 5], [6, 1, 2, 3, 4, 5], [7, 1, 2, 3, 4, 5], [7, 1, 2, 3, 4, 5], [7, 1, 2, 3, 4, 5],
    [8, 1, 2, 3, 4, 5], [8, 1, 2, 3, 4, 5], [8, 1, 2, 3, 4, 5],
  ];
}
