// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageReference`.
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

/// raft-ui recipe `messageReference` (`dist/components/message-item/message-reference.recipe.mjs`, index.mjs:13782).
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
    [2174, 2927, 2728, 2464, 1562, 511, 501, 500, 137, 1848, 1846, 1845, 1847, 2027, 1062, 2048, 1588, 2636, 2648, 807, 1853, 720, 2070, 1580, 2711, 591, 2874, 2368, 1000, 2033, 2039, 2729, 1950, 743],
    [2314, 2927],
    [2672, 2748, 2897, 1577, 2863, 2071, 1578, 2852],
    [2027, 2766, 2748, 2049, 2054, 2732, 175, 174, 339, 338],
    [2573, 733, 203, 2893, 2027, 2763, 2748, 2049, 2054, 143],
    [2573, 733, 204, 2893, 2027, 2764, 2748, 2049, 2054, 380, 391],
    [2927, 2728, 2464, 1562, 511, 501, 500, 137, 1848, 1846, 1845, 1847, 2027, 1062, 2048, 1588, 2636, 2648, 807, 1853, 720, 2070, 1580, 2711, 591, 2874, 2368, 1000, 2033, 2039, 2729, 1950, 743, 2169],
    [2048, 1588, 2648, 807, 721, 2066, 2174, 2927, 2728, 2368, 2464, 1562, 511, 501, 500, 137, 1848, 1846, 1845, 1847, 2025, 1062, 1572, 2850, 1457, 1456, 2930, 1955],
    [2048, 1588, 2648, 807, 721, 2066, 2927, 2728, 2368, 2464, 1562, 511, 501, 500, 137, 1848, 1846, 1845, 1847, 2025, 1062, 1572, 2850, 1457, 1456, 2930, 1955, 2169],
    [..._classPrefix0, 947, 2850, 1062, 1949, 742],
    [..._classPrefix1, 947, 2850, 1062, 1949, 742, 2169],
    [..._classPrefix0, 967, 2850, 1062, 1949, 742],
    [..._classPrefix1, 967, 2850, 1062, 1949, 742, 2169],
    [..._classPrefix0, 969, 2850, 1062, 1949, 742],
    [..._classPrefix1, 969, 2850, 1062, 1949, 742, 2169],
    [..._classPrefix0, 1063, 967, 2855],
    [..._classPrefix1, 1063, 967, 2855, 2169],
    [..._classPrefix0, 1058, 967, 2852],
    [..._classPrefix1, 1058, 967, 2852, 2169],
  ];
  static const List<int> _classPrefix0 = [2027, 2174, 2927, 2728, 2368, 2464, 1562, 501, 500, 137, 1848, 1846, 1845, 1847, 2048, 1588, 2636, 2648, 807, 1853, 720, 2070, 1580, 2711, 591, 504, 519];
  static const List<int> _classPrefix1 = [2027, 2927, 2728, 2368, 2464, 1562, 501, 500, 137, 1848, 1846, 1845, 1847, 2048, 1588, 2636, 2648, 807, 1853, 720, 2070, 1580, 2711, 591, 504, 519];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5], [6, 1, 2, 3, 4, 5], [0, 1, 2, 3, 4, 5], [7, 1, 2, 3, 4, 5], [8, 1, 2, 3, 4, 5],
    [7, 1, 2, 3, 4, 5], [9, 1, 2, 3, 4, 5], [10, 1, 2, 3, 4, 5], [9, 1, 2, 3, 4, 5], [11, 1, 2, 3, 4, 5],
    [12, 1, 2, 3, 4, 5], [11, 1, 2, 3, 4, 5], [13, 1, 2, 3, 4, 5], [14, 1, 2, 3, 4, 5], [13, 1, 2, 3, 4, 5],
    [13, 1, 2, 3, 4, 5], [14, 1, 2, 3, 4, 5], [13, 1, 2, 3, 4, 5], [15, 1, 2, 3, 4, 5], [16, 1, 2, 3, 4, 5],
    [15, 1, 2, 3, 4, 5], [17, 1, 2, 3, 4, 5], [18, 1, 2, 3, 4, 5], [17, 1, 2, 3, 4, 5],
  ];
}
