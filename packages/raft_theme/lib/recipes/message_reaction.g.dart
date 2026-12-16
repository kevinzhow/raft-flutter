// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageReaction`.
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

/// raft-ui recipe `messageReaction` (`dist/components/message-item/message-reaction.recipe.mjs`, index.mjs:14755).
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
    [2023, 2310, 2170, 2045, 2465, 2974, 2719, 1801, 1584, 2694, 2639, 2833, 2843, 952, 1945, 738, 1396, 1905, 2460, 1558, 428],
    [2784],
    [2023, 2045, 2050, 2067, 384, 376],
    [2022, 2454, 1573, 2802, 2861, 1568],
    [2023, 2310, 2045, 2050, 499, 1801, 2694, 2629, 503, 952, 2848, 1945, 738, 2460, 1558],
    [1518, 2741, 2045, 2054, 1583, 973, 2475, 82, 2199, 81, 80],
    [1518, 2045, 2050, 993, 2766, 2694, 2475, 2880, 2067, 2848, 2270, 2266, 1934, 1345, 733, 2460, 1558],
    [2023, 2045, 2310, 1526, 1583, 2476, 82, 2199, 81],
    [2023, 2045, 2310, 1526, 1583, 2695, 2476, 973, 2677, 2681, 2736, 2460],
    [2022, 2151, 2631, 2643, 2842, 1572],
    [1518, 2145, 1527, 2045, 1606],
    [2023, 2310, 2044, 2061],
    [2141, 2920],
    [2741, 2851],
    [2061, 2851],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14],
  ];
}
