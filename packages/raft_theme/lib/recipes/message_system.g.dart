// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageSystem`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftMessageSystemRecipe].
class RaftMessageSystemRecipeStyle {
  const RaftMessageSystemRecipeStyle({
    required this.systemRoot, required this.systemTime, required this.systemContent,
    required this.systemGroup, required this.systemGroupHeader, required this.systemGroupDisclosure,
    required this.systemGroupSummary, required this.systemGroupChevron});
  final RaftSlotStyle
    systemRoot, systemTime, systemContent, systemGroup, systemGroupHeader, systemGroupDisclosure,
    systemGroupSummary, systemGroupChevron;
  Map<String, RaftSlotStyle> get slots => {
    'systemRoot': systemRoot, 'systemTime': systemTime, 'systemContent': systemContent,
    'systemGroup': systemGroup, 'systemGroupHeader': systemGroupHeader,
    'systemGroupDisclosure': systemGroupDisclosure, 'systemGroupSummary': systemGroupSummary,
    'systemGroupChevron': systemGroupChevron};
}

/// raft-ui recipe `messageSystem` (`dist/components/system-message/system-message.recipe.mjs`, index.mjs:14996).
///
/// Used by: SystemMessage, SystemMessageContent, SystemMessageGroup, SystemMessageGroupChevron, SystemMessageGroupDisclosure, SystemMessageGroupHeader, SystemMessageGroupSummary, SystemMessageTime.
abstract final class RaftMessageSystemRecipe {
  static const String recipeName = 'messageSystem';
  static const List<String> slotNames = [
    'systemRoot', 'systemTime', 'systemContent', 'systemGroup', 'systemGroupHeader', 'systemGroupDisclosure',
    'systemGroupSummary', 'systemGroupChevron'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftMessageSystemRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftMessageSystemRecipeStyle(
      systemRoot: s[0], systemTime: s[1], systemContent: s[2], systemGroup: s[3], systemGroupHeader: s[4],
      systemGroupDisclosure: s[5], systemGroupSummary: s[6], systemGroupChevron: s[7]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1522, 2314, 2049, 2054, 1590, 2641, 2627, 2509, 1967, 1577, 2868, 2852, 905, 886, 881, 879, 791, 778, 775, 773],
    [2748, 2981, 1577, 2868, 2852],
    [2314, 2927, 2852],
    [1764],
    [1522, 2054, 2049, 1590, 2641, 2623, 2187, 1705, 1706, 905, 886, 881, 879, 791, 778, 775, 773],
    [1631, 2672, 1522, 2174, 2049, 406, 1806, 1588, 2703, 2637, 2648, 1577, 2868, 2852, 1940, 1953, 739, 2464, 1562],
    [2927],
    [2765, 2748, 2691, 2923, 2852],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7],
  ];
}
