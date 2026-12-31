// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `badge`.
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
    [..._classPrefix1, 989],
    [..._classPrefix1, 949],
    [..._classPrefix1, 1000],
    [..._classPrefix1, 984],
    [..._classPrefix1, 968],
    [..._classPrefix1, 966],
    [..._classPrefix0, 2369, 2907, 501, 9, 10, 141, 1471, 1465, 1481, 1474, 1473, 2801, 2802, 2804, 2805, 2803, 2807, 2806, 1803, 2321, 2054, 2711, 1572, 2809, 2874, 2033, 2039, 2682, 2689, 514, 1507, 1502, 945, 1577, 2868],
    [..._classPrefix1, 990],
    [..._classPrefix1, 998],
    [..._classPrefix1, 953],
    [..._classPrefix3, 956],
    [..._classPrefix3, 950],
    _classPrefix3,
    [..._classPrefix3, 985],
    [..._classPrefix3, 969],
    [..._classPrefix3, 967],
    [..._classPrefix3, 947],
    [..._classPrefix3, 991],
    [..._classPrefix3, 999],
    [..._classPrefix3, 954],
    [..._classPrefix4, 2855, 2033, 2037, 1505, 1500],
    [..._classPrefix5, 2839],
    [..._classPrefix5, 2862],
    [..._classPrefix5, 2835],
    [..._classPrefix5, 2876],
    [..._classPrefix5, 2884],
    [..._classPrefix5, 2846],
  ];
  static const List<int> _classPrefix0 = [2027, 2976, 2174, 2748, 2049, 1588, 2469, 2981, 2636, 2726];
  static const List<int> _classPrefix1 = [..._classPrefix0, 1579, 2841, 2369, 2907, 501, 9, 10, 141, 1471, 1465, 1481, 1474, 1473, 2801, 2802, 2804, 2805, 2803, 2807, 2806, 1803, 2321, 2054, 2711, 1572, 2809, 2874, 2033, 2039, 2682, 2689, 514, 1507, 1502];
  static const List<int> _classPrefix2 = [2027, 1821, 2976, 2314, 2174, 2748, 2049, 1588, 2469, 2981, 2694, 2636, 2726];
  static const List<int> _classPrefix3 = [..._classPrefix2, 1579, 2841, 1580, 2369, 2907, 504, 501, 9, 10, 141, 1471, 1465, 1481, 1474, 1473, 2801, 2802, 2804, 2805, 2803, 2807, 2806, 2850, 1506, 1501];
  static const List<int> _classPrefix4 = [..._classPrefix2, 2369, 2907, 504, 501, 9, 10, 141, 1471, 1465, 1481, 1474, 1473, 2801, 2802, 2804, 2805, 2803, 2807, 2806, 1577, 2868, 1578, 997];
  static const List<int> _classPrefix5 = [..._classPrefix4, 2033, 2037, 1505, 1500];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0], [1], [2], [3], [4], [5], [6], [7], [8], [9], [10], [11], [12], [13], [14], [15], [16], [17], [18],
    [19], [20], [21], [20], [20], [22], [20], [23], [24], [25], [26],
  ];
}
