// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `sans`.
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

/// raft-ui recipe `sans` (`dist/components/text/text.mjs`, index.mjs:17153).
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
    [2081, 1575, 1574, 2859, 2843],
    [2081, 1575, 1574, 2859, 2832],
    [2081, 1575, 1574, 2859, 2855],
    [2081, 1575, 1574, 2859, 2845],
    [2081, 1575, 1574, 2859, 2828],
    [2081, 1575, 1574, 2859, 2869],
    [2081, 1575, 1574, 2859, 2877],
    [2081, 1575, 1574, 2859, 2839],
    [2081, 1575, 1574, 2859, 2848],
    [2081, 1575, 1574, 2830, 2843],
    [2081, 1575, 1574, 2830, 2832],
    [2081, 1575, 1574, 2830, 2855],
    [2081, 1575, 1574, 2830, 2845],
    [2081, 1575, 1574, 2830, 2828],
    [2081, 1575, 1574, 2830, 2869],
    [2081, 1575, 1574, 2830, 2877],
    [2081, 1575, 1574, 2830, 2839],
    [2081, 1575, 1574, 2830, 2848],
    [2081, 1575, 1574, 2865, 2843],
    [2081, 1575, 1574, 2865, 2832],
    [2081, 1575, 1574, 2865, 2855],
    [2081, 1575, 1574, 2865, 2845],
    [2081, 1575, 1574, 2865, 2828],
    [2081, 1575, 1574, 2865, 2869],
    [2081, 1575, 1574, 2865, 2877],
    [2081, 1575, 1574, 2865, 2839],
    [2081, 1575, 1574, 2865, 2848],
    [2081, 1575, 1574, 2883, 2843],
    [2081, 1575, 1574, 2883, 2832],
    [2081, 1575, 1574, 2883, 2855],
    [2081, 1575, 1574, 2883, 2845],
    [2081, 1575, 1574, 2883, 2828],
    [2081, 1575, 1574, 2883, 2869],
    [2081, 1575, 1574, 2883, 2877],
    [2081, 1575, 1574, 2883, 2839],
    [2081, 1575, 1574, 2883, 2848],
    [2081, 1575, 2842, 1568, 2845],
    [2081, 1575, 2842, 1568, 2843],
    [2081, 1575, 2842, 1568, 2832],
    [2081, 1575, 2842, 1568, 2855],
    [2081, 1575, 2842, 1568, 2828],
    [2081, 1575, 2842, 1568, 2869],
    [2081, 1575, 2842, 1568, 2877],
    [2081, 1575, 2842, 1568, 2839],
    [2081, 1575, 2842, 1568, 2848],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0], [0], [1], [2], [3], [4], [5], [6], [7], [8], [9], [9], [10], [11], [12], [13], [14], [15], [16],
    [17], [18], [18], [19], [20], [21], [22], [23], [24], [25], [26], [27], [27], [28], [29], [30], [31],
    [32], [33], [34], [35], [36], [37], [38], [39], [36], [40], [41], [42], [43], [44],
  ];
}
