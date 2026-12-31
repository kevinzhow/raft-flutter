// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `heading`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `level` axis of `heading` (default `1`); `css` is the value as written in the raft-ui source.
enum RaftHeadingRecipeLevel {
  v1('1'), v2('2'), v3('3'), v4('4'), v5('5'), v6('6');
  const RaftHeadingRecipeLevel(this.css); final String css;
}

/// `variant` axis of `heading`; `css` is the value as written in the raft-ui source.
enum RaftHeadingRecipeVariant {
    default_('default'), primary('primary'), information('information'), note('note'), accent('accent'),
    success('success'), warning('warning'), danger('danger');
  const RaftHeadingRecipeVariant(this.css); final String css;
}

/// Resolved slots of [RaftHeadingRecipe].
class RaftHeadingRecipeStyle {
  const RaftHeadingRecipeStyle({required this.base});
  final RaftSlotStyle base;
  Map<String, RaftSlotStyle> get slots => {'base': base};
}

/// raft-ui recipe `heading` (`dist/components/text/text.mjs`, index.mjs:17143).
///
/// Used by: TextHeading.
abstract final class RaftHeadingRecipe {
  static const String recipeName = 'heading';
  static const List<String> slotNames = ['base'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('level', ['1', '2', '3', '4', '5', '6'], '1', false),
    RaftRecipeAxis('variant', ['default', 'primary', 'information', 'note', 'accent', 'success', 'warning', 'danger'], null, true)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftHeadingRecipeStyle resolve({
    RaftHeadingRecipeLevel? level, RaftHeadingRecipeVariant? variant,
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([level?.css, variant?.css], states, tokens);
    return RaftHeadingRecipeStyle(base: s[0]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2085, 1575, 1576, 2850, 2834, 2906],
    [2085, 1575, 1576, 2834, 2906, 2850],
    [2085, 1575, 1576, 2834, 2906, 2839],
    [2085, 1575, 1576, 2834, 2906, 2862],
    [2085, 1575, 1576, 2834, 2906, 2852],
    [2085, 1575, 1576, 2834, 2906, 2835],
    [2085, 1575, 1576, 2834, 2906, 2876],
    [2085, 1575, 1576, 2834, 2906, 2884],
    [2085, 1575, 1576, 2834, 2906, 2846],
    [2085, 1575, 1576, 2850, 2820, 2906],
    [2085, 1575, 1576, 2820, 2906, 2850],
    [2085, 1575, 1576, 2820, 2906, 2839],
    [2085, 1575, 1576, 2820, 2906, 2862],
    [2085, 1575, 1576, 2820, 2906, 2852],
    [2085, 1575, 1576, 2820, 2906, 2835],
    [2085, 1575, 1576, 2820, 2906, 2876],
    [2085, 1575, 1576, 2820, 2906, 2884],
    [2085, 1575, 1576, 2820, 2906, 2846],
    [2085, 1575, 1576, 2850, 2832, 2906],
    [2085, 1575, 1576, 2832, 2906, 2850],
    [2085, 1575, 1576, 2832, 2906, 2839],
    [2085, 1575, 1576, 2832, 2906, 2862],
    [2085, 1575, 1576, 2832, 2906, 2852],
    [2085, 1575, 1576, 2832, 2906, 2835],
    [2085, 1575, 1576, 2832, 2906, 2876],
    [2085, 1575, 1576, 2832, 2906, 2884],
    [2085, 1575, 1576, 2832, 2906, 2846],
    [2085, 1575, 1576, 2850, 2831, 2905],
    [2085, 1575, 1576, 2831, 2905, 2850],
    [2085, 1575, 1576, 2831, 2905, 2839],
    [2085, 1575, 1576, 2831, 2905, 2862],
    [2085, 1575, 1576, 2831, 2905, 2852],
    [2085, 1575, 1576, 2831, 2905, 2835],
    [2085, 1575, 1576, 2831, 2905, 2876],
    [2085, 1575, 1576, 2831, 2905, 2884],
    [2085, 1575, 1576, 2831, 2905, 2846],
    [2085, 1575, 1576, 2850, 2819],
    [2085, 1575, 1576, 2819, 2850],
    [2085, 1575, 1576, 2819, 2839],
    [2085, 1575, 1576, 2819, 2862],
    [2085, 1575, 1576, 2819, 2852],
    [2085, 1575, 1576, 2819, 2835],
    [2085, 1575, 1576, 2819, 2876],
    [2085, 1575, 1576, 2819, 2884],
    [2085, 1575, 1576, 2819, 2846],
    [2085, 1575, 1576, 2850, 2888],
    [2085, 1575, 1576, 2888, 2850],
    [2085, 1575, 1576, 2888, 2839],
    [2085, 1575, 1576, 2888, 2862],
    [2085, 1575, 1576, 2888, 2852],
    [2085, 1575, 1576, 2888, 2835],
    [2085, 1575, 1576, 2888, 2876],
    [2085, 1575, 1576, 2888, 2884],
    [2085, 1575, 1576, 2888, 2846],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0], [1], [2], [3], [4], [5], [6], [7], [8], [9], [10], [11], [12], [13], [14], [15], [16], [17], [18],
    [19], [20], [21], [22], [23], [24], [25], [26], [27], [28], [29], [30], [31], [32], [33], [34], [35],
    [36], [37], [38], [39], [40], [41], [42], [43], [44], [45], [46], [47], [48], [49], [50], [51], [52],
    [53],
  ];
}
