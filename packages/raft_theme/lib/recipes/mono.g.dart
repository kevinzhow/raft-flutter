// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `mono`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `size` axis of `mono` (default `code`); `css` is the value as written in the raft-ui source.
enum RaftMonoRecipeSize {
  code('code'), meta('meta'), tabular('tabular');
  const RaftMonoRecipeSize(this.css); final String css;
}

/// `variant` axis of `mono`; `css` is the value as written in the raft-ui source.
enum RaftMonoRecipeVariant {
    default_('default'), primary('primary'), information('information'), note('note'), accent('accent'),
    success('success'), warning('warning'), danger('danger'), muted('muted');
  const RaftMonoRecipeVariant(this.css); final String css;
}

/// Resolved slots of [RaftMonoRecipe].
class RaftMonoRecipeStyle {
  const RaftMonoRecipeStyle({required this.base});
  final RaftSlotStyle base;
  Map<String, RaftSlotStyle> get slots => {'base': base};
}

/// raft-ui recipe `mono` (`dist/components/text/text.mjs`, index.mjs:17172).
///
/// Used by: TextMono.
abstract final class RaftMonoRecipe {
  static const String recipeName = 'mono';
  static const List<String> slotNames = ['base'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('size', ['code', 'meta', 'tabular'], 'code', false),
    RaftRecipeAxis('variant', ['default', 'primary', 'information', 'note', 'accent', 'success', 'warning', 'danger', 'muted'], null, true)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftMonoRecipeStyle resolve({
    RaftMonoRecipeSize? size, RaftMonoRecipeVariant? variant, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([size?.css, variant?.css], states, tokens);
    return RaftMonoRecipeStyle(base: s[0]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2085, 1577, 1578, 2872, 2850],
    [2085, 1577, 1578, 2872, 2839],
    [2085, 1577, 1578, 2872, 2862],
    [2085, 1577, 1578, 2872, 2852],
    [2085, 1577, 1578, 2872, 2835],
    [2085, 1577, 1578, 2872, 2876],
    [2085, 1577, 1578, 2872, 2884],
    [2085, 1577, 1578, 2872, 2846],
    [2085, 1577, 1578, 2872, 2855],
    [2085, 1577, 1578, 2890, 2852],
    [2085, 1577, 1578, 2890, 2850],
    [2085, 1577, 1578, 2890, 2839],
    [2085, 1577, 1578, 2890, 2862],
    [2085, 1577, 1578, 2890, 2835],
    [2085, 1577, 1578, 2890, 2876],
    [2085, 1577, 1578, 2890, 2884],
    [2085, 1577, 1578, 2890, 2846],
    [2085, 1577, 1578, 2890, 2855],
    [2085, 1577, 1578, 2872, 2809, 2850],
    [2085, 1577, 1578, 2872, 2809, 2839],
    [2085, 1577, 1578, 2872, 2809, 2862],
    [2085, 1577, 1578, 2872, 2809, 2852],
    [2085, 1577, 1578, 2872, 2809, 2835],
    [2085, 1577, 1578, 2872, 2809, 2876],
    [2085, 1577, 1578, 2872, 2809, 2884],
    [2085, 1577, 1578, 2872, 2809, 2846],
    [2085, 1577, 1578, 2872, 2809, 2855],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0], [0], [1], [2], [3], [4], [5], [6], [7], [8], [9], [10], [11], [12], [9], [13], [14], [15], [16],
    [17], [18], [18], [19], [20], [21], [22], [23], [24], [25], [26],
  ];
}
