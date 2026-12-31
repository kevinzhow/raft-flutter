// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `tooltip`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftTooltipRecipe].
class RaftTooltipRecipeStyle {
  const RaftTooltipRecipeStyle({
    required this.trigger, required this.positioner, required this.content, required this.body,
    required this.bodyIcon, required this.bodyText, required this.arrow});
  final RaftSlotStyle trigger, positioner, content, body, bodyIcon, bodyText, arrow;
  Map<String, RaftSlotStyle> get slots => {
    'trigger': trigger, 'positioner': positioner, 'content': content, 'body': body, 'bodyIcon': bodyIcon,
    'bodyText': bodyText, 'arrow': arrow};
}

/// raft-ui recipe `tooltip` (`dist/components/tooltip/tooltip.mjs`, index.mjs:8370).
///
/// Used by: TooltipContent, TooltipTrigger.
abstract final class RaftTooltipRecipe {
  static const String recipeName = 'tooltip';
  static const List<String> slotNames = [
    'trigger', 'positioner', 'content', 'body', 'bodyIcon', 'bodyText', 'arrow'
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('longPress', ['true', 'false'], null, true),
    RaftRecipeAxis('hasLeadingIcon', ['true', 'false'], null, true)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftTooltipRecipeStyle resolve({
    bool? longPress, bool? hasLeadingIcon, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([longPress?.toString(), hasLeadingIcon?.toString()], states, tokens);
    return RaftTooltipRecipeStyle(
      trigger: s[0], positioner: s[1], content: s[2], body: s[3], bodyIcon: s[4], bodyText: s[5], arrow: s[6]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2726],
    [2047, 2999, 2573, 2464, 1248],
    [2573, 2672, 2026, 2170, 2314, 2638, 2650, 2456, 2464, 2914, 1485, 1495, 1439, 1438, 1306, 1304, 1360, 2338, 2701, 976, 2857, 2730, 2726, 1579, 1576, 2743, 1899, 1898],
    [1001, 2314, 2849, 2980, 2987, 37, 39, 34, 30, 427, 32, 33, 35, 36, 428, 38, 31],
    [2748, 363, 382, 378],
    [2314, 1523],
    [2573, 1522, 2470, 1184, 1150, 1149, 1174, 1170, 1179, 1180, 1168, 1160, 1158, 1159],
    [2314, 2849, 2980, 2987, 37, 39, 34, 30, 427, 32, 33, 35, 36, 428, 38, 31, 1522, 2049, 1603],
    [2726, 289],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6], [0, 1, 2, 7, 4, 5, 6], [0, 1, 2, 3, 4, 5, 6], [8, 1, 2, 3, 4, 5, 6],
    [8, 1, 2, 7, 4, 5, 6], [8, 1, 2, 3, 4, 5, 6], [0, 1, 2, 3, 4, 5, 6], [0, 1, 2, 7, 4, 5, 6],
    [0, 1, 2, 3, 4, 5, 6],
  ];
}
