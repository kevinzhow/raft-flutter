// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageSystem`.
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

/// raft-ui recipe `messageSystem` (`dist/components/system-message/system-message.recipe.mjs`, index.mjs:14608).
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
    [1442, 2188, 1926, 1931, 1508, 2481, 2467, 2365, 1865, 1496, 2697, 2681, 859, 843, 838, 836, 750, 737, 734, 732],
    [2579, 2801, 1496, 2697, 2681],
    [2188, 2754, 2681],
    [1673],
    [1442, 1931, 1926, 1508, 2481, 2463, 2059, 1618, 1619, 859, 843, 838, 836, 750, 737, 734, 732],
    [1547, 2511, 1442, 2046, 1926, 377, 1711, 1506, 2540, 2477, 2488, 1496, 2697, 2681, 1841, 1854, 702, 2322, 1481],
    [2754],
    [2596, 2579, 2529, 2751, 2681],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7],
  ];
}
