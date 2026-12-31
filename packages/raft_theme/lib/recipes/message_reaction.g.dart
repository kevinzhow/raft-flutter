// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageReaction`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftMessageReactionRecipe].
class RaftMessageReactionRecipeStyle {
  const RaftMessageReactionRecipeStyle({
    required this.chip, required this.errorIndicator, required this.glyph, required this.count,
    required this.addButton, required this.quickRow, required this.quickButton, required this.pickerContent,
    required this.pickerStatic, required this.tooltip, required this.tooltipNames, required this.tooltipName,
    required this.tooltipNameText, required this.tooltipSeparator, required this.tooltipMeta});
  final RaftSlotStyle
    chip, errorIndicator, glyph, count, addButton, quickRow, quickButton, pickerContent, pickerStatic,
    tooltip, tooltipNames, tooltipName, tooltipNameText, tooltipSeparator, tooltipMeta;
  Map<String, RaftSlotStyle> get slots => {
    'chip': chip, 'errorIndicator': errorIndicator, 'glyph': glyph, 'count': count, 'addButton': addButton,
    'quickRow': quickRow, 'quickButton': quickButton, 'pickerContent': pickerContent,
    'pickerStatic': pickerStatic, 'tooltip': tooltip, 'tooltipNames': tooltipNames,
    'tooltipName': tooltipName, 'tooltipNameText': tooltipNameText, 'tooltipSeparator': tooltipSeparator,
    'tooltipMeta': tooltipMeta};
}

/// raft-ui recipe `messageReaction` (`dist/components/message-item/message-reaction.recipe.mjs`, index.mjs:14760).
///
/// Used by: MessageReactionAddButton, MessageReactionChip, MessageReactionCount, MessageReactionErrorIndicator, MessageReactionGlyph, MessageReactionPickerContent, MessageReactionPickerStatic, MessageReactionQuickButton, MessageReactionQuickRow, MessageReactionTooltipContent, MessageReactionTooltipMeta, MessageReactionTooltipName, MessageReactionTooltipNameText, MessageReactionTooltipNames, MessageReactionTooltipSeparator.
abstract final class RaftMessageReactionRecipe {
  static const String recipeName = 'messageReaction';
  static const List<String> slotNames = [
    'chip', 'errorIndicator', 'glyph', 'count', 'addButton', 'quickRow', 'quickButton', 'pickerContent',
    'pickerStatic', 'tooltip', 'tooltipNames', 'tooltipName', 'tooltipNameText', 'tooltipSeparator',
    'tooltipMeta'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftMessageReactionRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftMessageReactionRecipeStyle(
      chip: s[0], errorIndicator: s[1], glyph: s[2], count: s[3], addButton: s[4], quickRow: s[5],
      quickButton: s[6], pickerContent: s[7], pickerStatic: s[8], tooltip: s[9], tooltipNames: s[10],
      tooltipName: s[11], tooltipNameText: s[12], tooltipSeparator: s[13], tooltipMeta: s[14]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2027, 2314, 2174, 2049, 2469, 2981, 2726, 1805, 1588, 2701, 2646, 2840, 2850, 956, 1949, 742, 1400, 1909, 2464, 1562, 430],
    [2791],
    [2027, 2049, 2054, 2071, 386, 378],
    [2026, 2458, 1577, 2809, 2868, 1572],
    [2027, 2314, 2049, 2054, 501, 1805, 2701, 2636, 505, 956, 2855, 1949, 742, 2464, 1562],
    [1522, 2748, 2049, 2058, 1587, 977, 2479, 82, 2203, 81, 80],
    [1522, 2049, 2054, 997, 2773, 2701, 2479, 2887, 2071, 2855, 2274, 2270, 1938, 1349, 737, 2464, 1562],
    [2027, 2049, 2314, 1530, 1587, 2480, 82, 2203, 81],
    [2027, 2049, 2314, 1530, 1587, 2702, 2480, 977, 2684, 2688, 2743, 2464],
    [2026, 2155, 2638, 2650, 2849, 1576],
    [1522, 2149, 1531, 2049, 1610],
    [2027, 2314, 2048, 2065],
    [2145, 2927],
    [2748, 2858],
    [2065, 2858],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14],
  ];
}
