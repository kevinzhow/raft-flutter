// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `sans`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `size` axis of `sans` (default `body`); `css` is the value as written in the raft-ui source.
enum RaftSansRecipeSize {
  large('large'), body('body'), small('small'), caption('caption'), group('group');
  const RaftSansRecipeSize(this.css); final String css;
}

/// `variant` axis of `sans`; `css` is the value as written in the raft-ui source.
enum RaftSansRecipeVariant {
    default_('default'), primary('primary'), information('information'), note('note'), accent('accent'),
    success('success'), warning('warning'), danger('danger'), muted('muted');
  const RaftSansRecipeVariant(this.css); final String css;
}

/// Resolved slots of [RaftSansRecipe].
class RaftSansRecipeStyle {
  const RaftSansRecipeStyle({required this.base});
  final RaftSlotStyle base;
  Map<String, RaftSlotStyle> get slots => {'base': base};
}

/// raft-ui recipe `sans` (`dist/components/text/text.mjs`, index.mjs:17158).
///
/// Used by: TextSans.
abstract final class RaftSansRecipe {
  static const String recipeName = 'sans';
  static const List<String> slotNames = ['base'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('size', ['large', 'body', 'small', 'caption', 'group'], 'body', false),
    RaftRecipeAxis('variant', ['default', 'primary', 'information', 'note', 'accent', 'success', 'warning', 'danger', 'muted'], null, true)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftSansRecipeStyle resolve({
    RaftSansRecipeSize? size, RaftSansRecipeVariant? variant, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([size?.css, variant?.css], states, tokens);
    return RaftSansRecipeStyle(base: s[0]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2085, 1579, 1578, 2866, 2850],
    [2085, 1579, 1578, 2866, 2839],
    [2085, 1579, 1578, 2866, 2862],
    [2085, 1579, 1578, 2866, 2852],
    [2085, 1579, 1578, 2866, 2835],
    [2085, 1579, 1578, 2866, 2876],
    [2085, 1579, 1578, 2866, 2884],
    [2085, 1579, 1578, 2866, 2846],
    [2085, 1579, 1578, 2866, 2855],
    [2085, 1579, 1578, 2837, 2850],
    [2085, 1579, 1578, 2837, 2839],
    [2085, 1579, 1578, 2837, 2862],
    [2085, 1579, 1578, 2837, 2852],
    [2085, 1579, 1578, 2837, 2835],
    [2085, 1579, 1578, 2837, 2876],
    [2085, 1579, 1578, 2837, 2884],
    [2085, 1579, 1578, 2837, 2846],
    [2085, 1579, 1578, 2837, 2855],
    [2085, 1579, 1578, 2872, 2850],
    [2085, 1579, 1578, 2872, 2839],
    [2085, 1579, 1578, 2872, 2862],
    [2085, 1579, 1578, 2872, 2852],
    [2085, 1579, 1578, 2872, 2835],
    [2085, 1579, 1578, 2872, 2876],
    [2085, 1579, 1578, 2872, 2884],
    [2085, 1579, 1578, 2872, 2846],
    [2085, 1579, 1578, 2872, 2855],
    [2085, 1579, 1578, 2890, 2850],
    [2085, 1579, 1578, 2890, 2839],
    [2085, 1579, 1578, 2890, 2862],
    [2085, 1579, 1578, 2890, 2852],
    [2085, 1579, 1578, 2890, 2835],
    [2085, 1579, 1578, 2890, 2876],
    [2085, 1579, 1578, 2890, 2884],
    [2085, 1579, 1578, 2890, 2846],
    [2085, 1579, 1578, 2890, 2855],
    [2085, 1579, 2849, 1572, 2852],
    [2085, 1579, 2849, 1572, 2850],
    [2085, 1579, 2849, 1572, 2839],
    [2085, 1579, 2849, 1572, 2862],
    [2085, 1579, 2849, 1572, 2835],
    [2085, 1579, 2849, 1572, 2876],
    [2085, 1579, 2849, 1572, 2884],
    [2085, 1579, 2849, 1572, 2846],
    [2085, 1579, 2849, 1572, 2855],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0], [0], [1], [2], [3], [4], [5], [6], [7], [8], [9], [9], [10], [11], [12], [13], [14], [15], [16],
    [17], [18], [18], [19], [20], [21], [22], [23], [24], [25], [26], [27], [27], [28], [29], [30], [31],
    [32], [33], [34], [35], [36], [37], [38], [39], [36], [40], [41], [42], [43], [44],
  ];
}
