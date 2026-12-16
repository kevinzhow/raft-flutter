// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `combobox`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `inputOwner` axis of `combobox`; `css` is the value as written in the raft-ui source.
enum RaftComboboxRecipeInputOwner {
  group('group'), control('control');
  const RaftComboboxRecipeInputOwner(this.css); final String css;
}

/// Resolved slots of [RaftComboboxRecipe].
class RaftComboboxRecipeStyle {
  const RaftComboboxRecipeStyle({
    required this.trigger, required this.triggerCount, required this.triggerIndicator, required this.control,
    required this.inputGroup, required this.input, required this.positioner, required this.content,
    required this.header, required this.separator, required this.listFrame, required this.list,
    required this.item, required this.itemIndicator, required this.label, required this.clear,
    required this.empty, required this.groupLabel, required this.chips, required this.chip,
    required this.chipRemove});
  final RaftSlotStyle
    trigger, triggerCount, triggerIndicator, control, inputGroup, input, positioner, content, header,
    separator, listFrame, list, item, itemIndicator, label, clear, empty, groupLabel, chips, chip, chipRemove;
  Map<String, RaftSlotStyle> get slots => {
    'trigger': trigger, 'triggerCount': triggerCount, 'triggerIndicator': triggerIndicator,
    'control': control, 'inputGroup': inputGroup, 'input': input, 'positioner': positioner,
    'content': content, 'header': header, 'separator': separator, 'listFrame': listFrame, 'list': list,
    'item': item, 'itemIndicator': itemIndicator, 'label': label, 'clear': clear, 'empty': empty,
    'groupLabel': groupLabel, 'chips': chips, 'chip': chip, 'chipRemove': chipRemove};
}

/// raft-ui recipe `combobox` (`dist/components/combobox/combobox.mjs`, index.mjs:9766).
///
/// Used by: ComboboxChip, ComboboxChipRemove, ComboboxChips, ComboboxClear, ComboboxContent, ComboboxControl, ComboboxEmpty, ComboboxGroupLabel, ComboboxHeader, ComboboxInput, ComboboxInputGroup, ComboboxItem, ComboboxItemIndicator, ComboboxLabel, ComboboxList, ComboboxPopup, ComboboxSeparator, ComboboxTagFilter, ComboboxTrigger, ComboboxTriggerCount, ComboboxTriggerIndicator, FilterMenu, FilterMenuButton, FilterMenuChips.
abstract final class RaftComboboxRecipe {
  static const String recipeName = 'combobox';
  static const List<String> slotNames = [
    'trigger', 'triggerCount', 'triggerIndicator', 'control', 'inputGroup', 'input', 'positioner', 'content',
    'header', 'separator', 'listFrame', 'list', 'item', 'itemIndicator', 'label', 'clear', 'empty',
    'groupLabel', 'chips', 'chip', 'chipRemove'
  ];
  static const List<RaftRecipeAxis> axes = [RaftRecipeAxis('inputOwner', ['group', 'control'], null, true)];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftComboboxRecipeStyle resolve({
    RaftComboboxRecipeInputOwner? inputOwner, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([inputOwner?.css], states, tokens);
    return RaftComboboxRecipeStyle(
      trigger: s[0], triggerCount: s[1], triggerIndicator: s[2], control: s[3], inputGroup: s[4], input: s[5],
      positioner: s[6], content: s[7], header: s[8], separator: s[9], listFrame: s[10], list: s[11],
      item: s[12], itemIndicator: s[13], label: s[14], clear: s[15], empty: s[16], groupLabel: s[17],
      chips: s[18], chip: s[19], chipRemove: s[20]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2023, 2719, 2045, 2049, 2460, 2, 1, 343, 342, 341, 1820, 1585, 2696, 1023, 993, 2631, 2837, 1576, 2848, 2029, 2034, 1940, 1335, 1343, 1340, 1338, 1558, 1469, 823, 339, 340],
    [2023, 2741, 2045, 2050, 1815, 2310, 2626, 1573, 2861, 1568],
    [2328, 1518, 2741, 2045, 2050, 376, 2704, 2845, 2436, 380, 385, 394],
    [1518, 2310, 2045, 1586, 2460, 372, 376, 5, 3, 4, 300, 6, 414, 2301, 2686, 1001, 1012, 969, 2632, 2641, 1575, 2831, 2843, 2915, 1487, 1493, 1924, 387, 354, 356, 415],
    [1518, 2045, 1002, 1789, 2231, 1586, 1013, 993, 2632, 2641, 2833, 2845, 381, 376, 1516, 1922, 1923],
    [2970, 2460, 2406, 2664],
    [2043, 2992, 2460, 1244, 1245],
    [2099, 1518, 1815, 2324, 1523, 2465, 2169, 2460, 2695, 973, 2843, 2736, 2677, 2681],
    [1518, 2045, 2049, 2632, 1586, 2644, 2579, 2519],
    [1824, 2741, 1000, 976],
    [2288],
    [2088, 2288, 1518, 1523, 2476, 2716],
    [1518, 2970, 2741, 1054, 2719, 2045, 2049, 2465, 2858, 2460, 2307, 1587, 2694, 2631, 2661, 1575, 2833, 1572, 2843, 2979, 993, 1934, 1345, 1418, 1286, 1288, 497, 499, 485, 492],
    [2569, 2328, 1518, 2741, 2045, 2050, 2843, 381, 376, 385, 394],
    [2081, 1575, 2834, 1568, 2845],
    [2023, 2045, 2050, 2569, 2435, 2460, 1445, 1444, 1802, 2310, 2694, 2630, 1575, 2837, 1576, 2848, 1936, 1949, 735, 1558, 381, 385, 394],
    [2634, 2649, 2858, 2833, 2845],
    [2646, 2631, 2608, 2490, 2834, 1568, 2845],
    [1518, 1527, 2045, 2301, 1585, 2686, 1001, 1012, 969, 2657, 2583, 2526, 101, 2915, 1487, 1493, 1924],
    [2023, 2310, 2170, 2045, 2465, 289, 290, 1819, 1585, 2694, 952, 2577, 2515, 2842, 1576, 2843, 1184, 1183, 1186, 1185, 1182, 1189, 1187, 1188],
    [2023, 2741, 2045, 2050, 2460, 2704, 2845, 1936, 735, 1540, 1541, 380, 2776, 1958, 1957, 1956, 2665, 2555, 2557, 2556],
    [2970, 2460, 2406, 2664, 2310, 1519, 1000, 993, 2475, 1575, 2833, 2843, 2529],
    [2970, 2406, 2664, 2310, 1519, 2701, 1000, 993, 2475, 2737, 2460, 2676, 1565, 1567, 1554, 1556, 1575, 2831, 1574, 2843, 2529],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20],
    [0, 1, 2, 3, 4, 21, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20],
    [0, 1, 2, 3, 4, 22, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20],
  ];
}
