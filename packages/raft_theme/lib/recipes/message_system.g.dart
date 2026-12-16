// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageSystem`.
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

/// raft-ui recipe `messageSystem` (`dist/components/system-message/system-message.recipe.mjs`, index.mjs:14991).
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
    [1518, 2310, 2045, 2050, 1586, 2634, 2620, 2505, 1963, 1573, 2861, 2845, 901, 882, 877, 875, 787, 774, 771, 769],
    [2741, 2974, 1573, 2861, 2845],
    [2310, 2920, 2845],
    [1760],
    [1518, 2050, 2045, 1586, 2634, 2616, 2183, 1701, 1702, 901, 882, 877, 875, 787, 774, 771, 769],
    [1627, 2665, 1518, 2170, 2045, 404, 1802, 1584, 2696, 2630, 2641, 1573, 2861, 2845, 1936, 1949, 735, 2460, 1558],
    [2920],
    [2758, 2741, 2684, 2916, 2845],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7],
  ];
}
