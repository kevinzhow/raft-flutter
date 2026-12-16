// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `badge`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `appearance` axis of `badge` (default `solid`); `css` is the value as written in the raft-ui source.
enum RaftBadgeRecipeAppearance {
  solid('solid'), soft('soft'), outline('outline');
  const RaftBadgeRecipeAppearance(this.css); final String css;
}

/// `variant` axis of `badge` (default `default`); `css` is the value as written in the raft-ui source.
enum RaftBadgeRecipeVariant {
    default_('default'), primary('primary'), you('you'), busy('busy'), information('information'),
    muted('muted'), accent('accent'), success('success'), warning('warning'), danger('danger');
  const RaftBadgeRecipeVariant(this.css); final String css;
}

/// Resolved slots of [RaftBadgeRecipe].
class RaftBadgeRecipeStyle {
  const RaftBadgeRecipeStyle({required this.root});
  final RaftSlotStyle root;
  Map<String, RaftSlotStyle> get slots => {'root': root};
}

/// raft-ui recipe `badge` (`dist/components/badge/badge.mjs`, index.mjs:3718).
///
/// Used by: Badge.
abstract final class RaftBadgeRecipe {
  static const String recipeName = 'badge';
  static const List<String> slotNames = ['root'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('appearance', ['solid', 'soft', 'outline'], 'solid', false),
    RaftRecipeAxis('variant', ['default', 'primary', 'you', 'busy', 'information', 'muted', 'accent', 'success', 'warning', 'danger'], 'default', false)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftBadgeRecipeStyle resolve({
    RaftBadgeRecipeAppearance? appearance, RaftBadgeRecipeVariant? variant,
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([appearance?.css, variant?.css], states, tokens);
    return RaftBadgeRecipeStyle(root: s[0]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [..._classPrefix1, 985],
    [..._classPrefix1, 945],
    [..._classPrefix1, 996],
    [..._classPrefix1, 980],
    [..._classPrefix1, 964],
    [..._classPrefix1, 962],
    [..._classPrefix0, 2365, 2900, 499, 9, 10, 140, 1467, 1461, 1477, 1470, 1469, 2794, 2795, 2797, 2798, 2796, 2800, 2799, 1799, 2317, 2050, 2704, 1568, 2802, 2867, 2029, 2035, 2675, 2682, 512, 1503, 1498, 941, 1573, 2861],
    [..._classPrefix1, 986],
    [..._classPrefix1, 994],
    [..._classPrefix1, 949],
    [..._classPrefix3, 952],
    [..._classPrefix3, 946],
    _classPrefix3,
    [..._classPrefix3, 981],
    [..._classPrefix3, 965],
    [..._classPrefix3, 963],
    [..._classPrefix3, 943],
    [..._classPrefix3, 987],
    [..._classPrefix3, 995],
    [..._classPrefix3, 950],
    [..._classPrefix4, 2848, 2029, 2033, 1501, 1496],
    [..._classPrefix5, 2832],
    [..._classPrefix5, 2855],
    [..._classPrefix5, 2828],
    [..._classPrefix5, 2869],
    [..._classPrefix5, 2877],
    [..._classPrefix5, 2839],
  ];
  static const List<int> _classPrefix0 = [2023, 2969, 2170, 2741, 2045, 1584, 2465, 2974, 2629, 2719];
  static const List<int> _classPrefix1 = [..._classPrefix0, 1575, 2834, 2365, 2900, 499, 9, 10, 140, 1467, 1461, 1477, 1470, 1469, 2794, 2795, 2797, 2798, 2796, 2800, 2799, 1799, 2317, 2050, 2704, 1568, 2802, 2867, 2029, 2035, 2675, 2682, 512, 1503, 1498];
  static const List<int> _classPrefix2 = [2023, 1817, 2969, 2310, 2170, 2741, 2045, 1584, 2465, 2974, 2687, 2629, 2719];
  static const List<int> _classPrefix3 = [..._classPrefix2, 1575, 2834, 1576, 2365, 2900, 502, 499, 9, 10, 140, 1467, 1461, 1477, 1470, 1469, 2794, 2795, 2797, 2798, 2796, 2800, 2799, 2843, 1502, 1497];
  static const List<int> _classPrefix4 = [..._classPrefix2, 2365, 2900, 502, 499, 9, 10, 140, 1467, 1461, 1477, 1470, 1469, 2794, 2795, 2797, 2798, 2796, 2800, 2799, 1573, 2861, 1574, 993];
  static const List<int> _classPrefix5 = [..._classPrefix4, 2029, 2033, 1501, 1496];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0], [1], [2], [3], [4], [5], [6], [7], [8], [9], [10], [11], [12], [13], [14], [15], [16], [17], [18],
    [19], [20], [21], [20], [20], [22], [20], [23], [24], [25], [26],
  ];
}
