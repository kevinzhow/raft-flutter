// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageReference`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `variant` axis of `messageReference` (default `muted`); `css` is the value as written in the raft-ui source.
enum RaftMessageReferenceRecipeVariant {
    primary('primary'), secondary('secondary'), accent('accent'), muted('muted'), info('info'), link('link'),
    pending('pending'), unavailable('unavailable');
  const RaftMessageReferenceRecipeVariant(this.css); final String css;
}

/// Resolved slots of [RaftMessageReferenceRecipe].
class RaftMessageReferenceRecipeStyle {
  const RaftMessageReferenceRecipeStyle({
    required this.root, required this.chipLabel, required this.suffix, required this.icon,
    required this.indicator, required this.readMark});
  final RaftSlotStyle root, chipLabel, suffix, icon, indicator, readMark;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'chipLabel': chipLabel, 'suffix': suffix, 'icon': icon, 'indicator': indicator,
    'readMark': readMark};
}

/// raft-ui recipe `messageReference` (`dist/components/message-item/message-reference.recipe.mjs`, index.mjs:13777).
///
/// Used by: MessageReferenceChip, MessageReferenceIcon, MessageReferenceIndicator, MessageReferenceLabel, MessageReferencePending, MessageReferenceReadMark, MessageReferenceSuffix, MessageReferenceText, MessageReferenceUnavailable.
abstract final class RaftMessageReferenceRecipe {
  static const String recipeName = 'messageReference';
  static const List<String> slotNames = ['root', 'chipLabel', 'suffix', 'icon', 'indicator', 'readMark'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('variant', ['primary', 'secondary', 'accent', 'muted', 'info', 'link', 'pending', 'unavailable'], 'muted', false),
    RaftRecipeAxis('capped', ['true', 'false'], null, true)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftMessageReferenceRecipeStyle resolve({
    RaftMessageReferenceRecipeVariant? variant, bool? capped, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([variant?.css, capped?.toString()], states, tokens);
    return RaftMessageReferenceRecipeStyle(
      root: s[0], chipLabel: s[1], suffix: s[2], icon: s[3], indicator: s[4], readMark: s[5]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2170, 2920, 2721, 2460, 1558, 509, 499, 498, 136, 1844, 1842, 1841, 1843, 2023, 1058, 2044, 1584, 2629, 2641, 803, 1849, 716, 2066, 1576, 2704, 589, 2867, 2364, 996, 2029, 2035, 2722, 1946, 739],
    [2310, 2920],
    [2665, 2741, 2890, 1573, 2856, 2067, 1574, 2845],
    [2023, 2759, 2741, 2045, 2050, 2725, 174, 173, 337, 336],
    [2569, 729, 202, 2886, 2023, 2756, 2741, 2045, 2050, 142],
    [2569, 729, 203, 2886, 2023, 2757, 2741, 2045, 2050, 378, 389],
    [2920, 2721, 2460, 1558, 509, 499, 498, 136, 1844, 1842, 1841, 1843, 2023, 1058, 2044, 1584, 2629, 2641, 803, 1849, 716, 2066, 1576, 2704, 589, 2867, 2364, 996, 2029, 2035, 2722, 1946, 739, 2165],
    [2044, 1584, 2641, 803, 717, 2062, 2170, 2920, 2721, 2364, 2460, 1558, 509, 499, 498, 136, 1844, 1842, 1841, 1843, 2021, 1058, 1568, 2843, 1453, 1452, 2923, 1951],
    [2044, 1584, 2641, 803, 717, 2062, 2920, 2721, 2364, 2460, 1558, 509, 499, 498, 136, 1844, 1842, 1841, 1843, 2021, 1058, 1568, 2843, 1453, 1452, 2923, 1951, 2165],
    [..._classPrefix0, 943, 2843, 1058, 1945, 738],
    [..._classPrefix1, 943, 2843, 1058, 1945, 738, 2165],
    [..._classPrefix0, 963, 2843, 1058, 1945, 738],
    [..._classPrefix1, 963, 2843, 1058, 1945, 738, 2165],
    [..._classPrefix0, 965, 2843, 1058, 1945, 738],
    [..._classPrefix1, 965, 2843, 1058, 1945, 738, 2165],
    [..._classPrefix0, 1059, 963, 2848],
    [..._classPrefix1, 1059, 963, 2848, 2165],
    [..._classPrefix0, 1054, 963, 2845],
    [..._classPrefix1, 1054, 963, 2845, 2165],
  ];
  static const List<int> _classPrefix0 = [2023, 2170, 2920, 2721, 2364, 2460, 1558, 499, 498, 136, 1844, 1842, 1841, 1843, 2044, 1584, 2629, 2641, 803, 1849, 716, 2066, 1576, 2704, 589, 502, 517];
  static const List<int> _classPrefix1 = [2023, 2920, 2721, 2364, 2460, 1558, 499, 498, 136, 1844, 1842, 1841, 1843, 2044, 1584, 2629, 2641, 803, 1849, 716, 2066, 1576, 2704, 589, 502, 517];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5], [6, 1, 2, 3, 4, 5], [0, 1, 2, 3, 4, 5], [7, 1, 2, 3, 4, 5], [8, 1, 2, 3, 4, 5],
    [7, 1, 2, 3, 4, 5], [9, 1, 2, 3, 4, 5], [10, 1, 2, 3, 4, 5], [9, 1, 2, 3, 4, 5], [11, 1, 2, 3, 4, 5],
    [12, 1, 2, 3, 4, 5], [11, 1, 2, 3, 4, 5], [13, 1, 2, 3, 4, 5], [14, 1, 2, 3, 4, 5], [13, 1, 2, 3, 4, 5],
    [13, 1, 2, 3, 4, 5], [14, 1, 2, 3, 4, 5], [13, 1, 2, 3, 4, 5], [15, 1, 2, 3, 4, 5], [16, 1, 2, 3, 4, 5],
    [15, 1, 2, 3, 4, 5], [17, 1, 2, 3, 4, 5], [18, 1, 2, 3, 4, 5], [17, 1, 2, 3, 4, 5],
  ];
}
