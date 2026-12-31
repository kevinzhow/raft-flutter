// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `combobox`.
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
    [2027, 2726, 2049, 2053, 2464, 2, 1, 345, 344, 343, 1824, 1589, 2703, 1027, 997, 2638, 2844, 1580, 2855, 2033, 2038, 1944, 1339, 1347, 1344, 1342, 1562, 1473, 827, 341, 342],
    [2027, 2748, 2049, 2054, 1819, 2314, 2633, 1577, 2868, 1572],
    [2332, 1522, 2748, 2049, 2054, 378, 2711, 2852, 2440, 382, 387, 396],
    [1522, 2314, 2049, 1590, 2464, 374, 378, 5, 3, 4, 302, 6, 416, 2305, 2693, 1005, 1016, 973, 2639, 2648, 1579, 2838, 2850, 2922, 1491, 1497, 1928, 389, 356, 358, 417],
    [1522, 2049, 1006, 1793, 2235, 1590, 1017, 997, 2639, 2648, 2840, 2852, 383, 378, 1520, 1926, 1927],
    [2977, 2464, 2410, 2671],
    [2047, 2999, 2464, 1248, 1249],
    [2103, 1522, 1819, 2328, 1527, 2469, 2173, 2464, 2702, 977, 2850, 2743, 2684, 2688],
    [1522, 2049, 2053, 2639, 1590, 2651, 2586, 2523],
    [1828, 2748, 1004, 980],
    [2292],
    [2092, 2292, 1522, 1527, 2480, 2723],
    [1522, 2977, 2748, 1058, 2726, 2049, 2053, 2469, 2865, 2464, 2311, 1591, 2701, 2638, 2668, 1579, 2840, 1576, 2850, 2986, 997, 1938, 1349, 1422, 1290, 1292, 499, 501, 487, 494],
    [2573, 2332, 1522, 2748, 2049, 2054, 2850, 383, 378, 387, 396],
    [2085, 1579, 2841, 1572, 2852],
    [2027, 2049, 2054, 2573, 2439, 2464, 1449, 1448, 1806, 2314, 2701, 2637, 1579, 2844, 1580, 2855, 1940, 1953, 739, 1562, 383, 387, 396],
    [2641, 2656, 2865, 2840, 2852],
    [2653, 2638, 2615, 2494, 2841, 1572, 2852],
    [1522, 1531, 2049, 2305, 1589, 2693, 1005, 1016, 973, 2664, 2590, 2530, 102, 2922, 1491, 1497, 1928],
    [2027, 2314, 2174, 2049, 2469, 290, 291, 1823, 1589, 2701, 956, 2584, 2519, 2849, 1580, 2850, 1188, 1187, 1190, 1189, 1186, 1193, 1191, 1192],
    [2027, 2748, 2049, 2054, 2464, 2711, 2852, 1940, 739, 1544, 1545, 382, 2783, 1962, 1961, 1960, 2672, 2559, 2561, 2560],
    [2977, 2464, 2410, 2671, 2314, 1523, 1004, 997, 2479, 1579, 2840, 2850, 2533],
    [2977, 2410, 2671, 2314, 1523, 2708, 1004, 997, 2479, 2744, 2464, 2683, 1569, 1571, 1558, 1560, 1579, 2838, 1578, 2850, 2533],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20],
    [0, 1, 2, 3, 4, 21, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20],
    [0, 1, 2, 3, 4, 22, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20],
  ];
}
