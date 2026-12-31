// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `select`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `chrome` axis of `select` (default `default`); `css` is the value as written in the raft-ui source.
enum RaftSelectRecipeChrome {
  default_('default'), field('field');
  const RaftSelectRecipeChrome(this.css); final String css;
}

/// Resolved slots of [RaftSelectRecipe].
class RaftSelectRecipeStyle {
  const RaftSelectRecipeStyle({
    required this.trigger, required this.icon, required this.value, required this.fitFrame,
    required this.sizer, required this.sizerLabel, required this.sizerPlaceholder, required this.positioner,
    required this.content, required this.listFrame, required this.list, required this.item,
    required this.actionItem, required this.itemLeading, required this.itemIndicator, required this.itemText,
    required this.itemDescription, required this.label, required this.group, required this.groupLabel,
    required this.separator, required this.scrollArrow, required this.empty});
  final RaftSlotStyle
    trigger, icon, value, fitFrame, sizer, sizerLabel, sizerPlaceholder, positioner, content, listFrame, list,
    item, actionItem, itemLeading, itemIndicator, itemText, itemDescription, label, group, groupLabel,
    separator, scrollArrow, empty;
  Map<String, RaftSlotStyle> get slots => {
    'trigger': trigger, 'icon': icon, 'value': value, 'fitFrame': fitFrame, 'sizer': sizer,
    'sizerLabel': sizerLabel, 'sizerPlaceholder': sizerPlaceholder, 'positioner': positioner,
    'content': content, 'listFrame': listFrame, 'list': list, 'item': item, 'actionItem': actionItem,
    'itemLeading': itemLeading, 'itemIndicator': itemIndicator, 'itemText': itemText,
    'itemDescription': itemDescription, 'label': label, 'group': group, 'groupLabel': groupLabel,
    'separator': separator, 'scrollArrow': scrollArrow, 'empty': empty};
}

/// raft-ui recipe `select` (`dist/components/select/select.mjs`, index.mjs:10305).
///
/// Used by: SelectActionItem, SelectContent, SelectGroup, SelectGroupLabel, SelectIcon, SelectItem, SelectItemDescription, SelectItemIndicator, SelectItemLeading, SelectItemText, SelectLabel, SelectList, SelectPopup, SelectScrollDownArrow, SelectScrollUpArrow, SelectSeparator, SelectTrigger, SelectValue.
abstract final class RaftSelectRecipe {
  static const String recipeName = 'select';
  static const List<String> slotNames = [
    'trigger', 'icon', 'value', 'fitFrame', 'sizer', 'sizerLabel', 'sizerPlaceholder', 'positioner',
    'content', 'listFrame', 'list', 'item', 'actionItem', 'itemLeading', 'itemIndicator', 'itemText',
    'itemDescription', 'label', 'group', 'groupLabel', 'separator', 'scrollArrow', 'empty'
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('chrome', ['default', 'field'], 'default', false),
    RaftRecipeAxis('fit', ['true', 'false'], null, true)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftSelectRecipeStyle resolve({
    RaftSelectRecipeChrome? chrome, bool? fit, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([chrome?.css, fit?.toString()], states, tokens);
    return RaftSelectRecipeStyle(
      trigger: s[0], icon: s[1], value: s[2], fitFrame: s[3], sizer: s[4], sizerLabel: s[5],
      sizerPlaceholder: s[6], positioner: s[7], content: s[8], listFrame: s[9], list: s[10], item: s[11],
      actionItem: s[12], itemLeading: s[13], itemIndicator: s[14], itemText: s[15], itemDescription: s[16],
      label: s[17], group: s[18], groupLabel: s[19], separator: s[20], scrollArrow: s[21], empty: s[22]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [..._classPrefix1, 2977, 1590, 2693, 2590, 2522, 1005, 1016, 1943, 2875, 1580, 2850, 1384, 1385, 1286, 1472, 1276, 1459, 1364, 1368, 1365, 1366, 418, 419],
    [2332, 1522, 2748, 2049, 2054, 2923, 378, 2852, 2440, 383, 387, 396],
    [1001, 2314, 1523, 2927, 2865],
    [1615, 2314, 1523, 1621],
    [1051, 2716, 1522, 1789, 1527, 2469, 2573, 2046, 2726],
    [2981, 1580],
    [2981, 1576],
    [2047, 2999, 2464, 1248, 1249],
    [2103, 2672, 1522, 2329, 1527, 2469, 2173, 2464, 2702, 977, 2480, 2850, 2743, 2684, 2688],
    [192, 2292],
    [2092, 2292, 2724, 1522, 1527, 2635],
    [..._classPrefix2, 2840, 1576, 2850, 997, 1938, 1349, 1422, 1419, 1290, 1292, 374, 378, 390, 355, 358],
    [..._classPrefix3, 2840, 1576, 2855, 997, 1938, 1349, 1290, 1292, 374, 378, 355, 358],
    [1522, 2748, 2049, 2054, 499, 501, 2767, 2855, 374, 378, 355, 358],
    [2573, 2332, 1522, 2748, 2049, 2054, 2850, 383, 378, 387, 396],
    [2314, 1523, 2079, 2986],
    [2454, 2314, 860, 2986, 689, 1579, 2841, 1578, 2852],
    [2085, 1579, 2849, 1580, 2855],
    [1522, 1527],
    [2653, 2638, 2615, 2494, 2841, 1572, 2852],
    [1828, 2748, 1004, 192, 2362, 980],
    [733, 2041, 3000, 1522, 1805, 2977, 1058, 2049, 2054, 2464, 1074, 1073, 499, 501, 977, 2852],
    [2638, 2653, 2865, 2840, 2852],
    [..._classPrefix1, 1590, 2693, 2590, 2522, 1005, 1016, 1943, 2875, 1580, 2850, 1384, 1385, 1286, 1472, 1276, 1459, 1364, 1368, 1365, 1366, 418, 419, 2974, 2320, 2150],
    [..._classPrefix0, 2977, 1590, 1005, 1016, 1943, 2850, 1385, 1286, 1472, 1276, 1459, 1364, 1368, 1365, 1366, 418, 419, 2639, 2848, 1574, 0, 8, 1820, 2693, 2648, 1383],
    [2981, 1574],
    [..._classPrefix2, 2850, 997, 1938, 1349, 1422, 1419, 1290, 1292, 374, 378, 390, 355, 358, 2848, 1574, 7],
    [..._classPrefix3, 2855, 997, 1938, 1349, 1290, 1292, 374, 378, 355, 358, 2848, 1574],
    [..._classPrefix0, 1590, 1005, 1016, 1943, 2850, 1385, 1286, 1472, 1276, 1459, 1364, 1368, 1365, 1366, 418, 419, 2639, 2848, 1574, 0, 8, 1820, 2693, 2648, 1383, 2974, 2320, 2150],
  ];
  static const List<int> _classPrefix0 = [2027, 2726, 2049, 2053, 2464, 1367, 2, 1, 347, 346, 420];
  static const List<int> _classPrefix1 = [..._classPrefix0, 1820];
  static const List<int> _classPrefix2 = [1522, 2977, 2748, 1058, 2726, 2049, 2053, 2469, 2865, 2464, 2311, 1531, 1605, 1610, 2701, 2638, 2668];
  static const List<int> _classPrefix3 = [1522, 2977, 2748, 1058, 2726, 2049, 1591, 2469, 2865, 2464, 2311, 2701, 2638, 2668];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22],
    [23, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22],
    [24, 1, 2, 3, 4, 25, 25, 7, 8, 9, 10, 26, 27, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22],
    [28, 1, 2, 3, 4, 25, 25, 7, 8, 9, 10, 26, 27, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22],
    [24, 1, 2, 3, 4, 25, 25, 7, 8, 9, 10, 26, 27, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22],
  ];
}
