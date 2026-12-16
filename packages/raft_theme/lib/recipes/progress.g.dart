// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `progress`.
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

/// raft-ui recipe `progress` (`dist/components/progress/progress.mjs`, index.mjs:16723).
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
    [..._classPrefix0, 602],
    [1518, 2310, 2045, 2049, 1588],
    [2310, 2920, 2842, 1576, 2843],
    [2741, 2802, 1573, 2861, 2845],
    [2665, 2970, 2465, 932, 1792, 1664, 1655, 2704],
    [997, 1822, 931, 2912, 1482, 1493, 1351, 1096, 1355, 1353, 1352, 2692, 2032, 2035],
    [..._classPrefix0, 603],
    [..._classPrefix0, 604],
    [..._classPrefix0, 600],
  ];
  static const List<int> _classPrefix0 = [1755, 1611, 2970, 2310, 1585, 605, 606, 1575, 1269];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5], [0, 1, 2, 3, 4, 5], [0, 1, 2, 3, 4, 5], [0, 1, 2, 3, 4, 5], [0, 1, 2, 3, 4, 5],
    [0, 1, 2, 3, 4, 5], [0, 1, 2, 3, 4, 5], [0, 1, 2, 3, 4, 5], [0, 1, 2, 3, 4, 5], [6, 1, 2, 3, 4, 5],
    [6, 1, 2, 3, 4, 5], [6, 1, 2, 3, 4, 5], [7, 1, 2, 3, 4, 5], [7, 1, 2, 3, 4, 5], [7, 1, 2, 3, 4, 5],
    [8, 1, 2, 3, 4, 5], [8, 1, 2, 3, 4, 5], [8, 1, 2, 3, 4, 5],
  ];
}
