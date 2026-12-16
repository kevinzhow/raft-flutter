// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `tooltip`.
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
    [2719],
    [2043, 2992, 2569, 2460, 1244],
    [2569, 2665, 2022, 2166, 2310, 2631, 2643, 2452, 2460, 2907, 1481, 1491, 1435, 1434, 1302, 1300, 1356, 2334, 2694, 972, 2850, 2723, 2719, 1575, 1572, 2736, 1895, 1894],
    [997, 2310, 2842, 2973, 2980, 37, 39, 34, 30, 425, 32, 33, 35, 36, 426, 38, 31],
    [2741, 361, 380, 376],
    [2310, 1519],
    [2569, 1518, 2466, 1180, 1146, 1145, 1170, 1166, 1175, 1176, 1164, 1156, 1154, 1155],
    [2310, 2842, 2973, 2980, 37, 39, 34, 30, 425, 32, 33, 35, 36, 426, 38, 31, 1518, 2045, 1599],
    [2719, 288],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6], [0, 1, 2, 7, 4, 5, 6], [0, 1, 2, 3, 4, 5, 6], [8, 1, 2, 3, 4, 5, 6],
    [8, 1, 2, 7, 4, 5, 6], [8, 1, 2, 3, 4, 5, 6], [0, 1, 2, 3, 4, 5, 6], [0, 1, 2, 7, 4, 5, 6],
    [0, 1, 2, 3, 4, 5, 6],
  ];
}
