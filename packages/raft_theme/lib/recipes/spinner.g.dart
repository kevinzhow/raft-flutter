// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `spinner`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `size` axis of `spinner` (default `sm`); `css` is the value as written in the raft-ui source.
enum RaftSpinnerRecipeSize {
  xs('xs'), sm('sm'), md('md'), lg('lg');
  const RaftSpinnerRecipeSize(this.css); final String css;
}

/// `variant` axis of `spinner`; `css` is the value as written in the raft-ui source.
enum RaftSpinnerRecipeVariant {
  default_('default'), inverse('inverse');
  const RaftSpinnerRecipeVariant(this.css); final String css;
}

/// Resolved slots of [RaftSpinnerRecipe].
class RaftSpinnerRecipeStyle {
  const RaftSpinnerRecipeStyle({required this.root, required this.ring, required this.pixel});
  final RaftSlotStyle root, ring, pixel;
  Map<String, RaftSlotStyle> get slots => {'root': root, 'ring': ring, 'pixel': pixel};
}

/// raft-ui recipe `spinner` (`dist/components/spinner/spinner.mjs`, index.mjs:678).
///
/// Used by: Spinner.
abstract final class RaftSpinnerRecipe {
  static const String recipeName = 'spinner';
  static const List<String> slotNames = ['root', 'ring', 'pixel'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('size', ['xs', 'sm', 'md', 'lg'], 'sm', false),
    RaftRecipeAxis('variant', ['default', 'inverse'], null, true)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftSpinnerRecipeStyle resolve({
    RaftSpinnerRecipeSize? size, RaftSpinnerRecipeVariant? variant,
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([size?.css, variant?.css], states, tokens);
    return RaftSpinnerRecipeStyle(root: s[0], ring: s[1], pixel: s[2]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2511, 1908, 2579, 1926, 1931, 1948, 2674, 584, 581],
    [2579, 1532, 2616, 1542, 1503],
    [949, 2585, 2533, 903, 2305],
    [2511, 1908, 2579, 1926, 1931, 1948, 584, 581, 2682],
    [2511, 1908, 2579, 1926, 1931, 1948, 2674, 585, 582],
    [2511, 1908, 2579, 1926, 1931, 1948, 585, 582, 2682],
    [2511, 1908, 2579, 1926, 1931, 1948, 2674, 586, 582],
    [2511, 1908, 2579, 1926, 1931, 1948, 586, 582, 2682],
    [2511, 1908, 2579, 1926, 1931, 1948, 2674, 587, 583],
    [2511, 1908, 2579, 1926, 1931, 1948, 587, 583, 2682],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2], [0, 1, 2], [3, 1, 2], [4, 1, 2], [4, 1, 2], [5, 1, 2], [6, 1, 2], [6, 1, 2], [7, 1, 2],
    [8, 1, 2], [8, 1, 2], [9, 1, 2],
  ];
}
