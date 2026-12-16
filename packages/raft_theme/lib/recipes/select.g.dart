// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `select`.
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
    [..._classPrefix1, 2970, 1586, 2686, 2583, 2518, 1001, 1012, 1939, 2868, 1576, 2843, 1380, 1381, 1282, 1468, 1272, 1455, 1360, 1364, 1361, 1362, 416, 417],
    [2328, 1518, 2741, 2045, 2050, 2916, 376, 2845, 2436, 381, 385, 394],
    [997, 2310, 1519, 2920, 2858],
    [1611, 2310, 1519, 1617],
    [1047, 2709, 1518, 1785, 1523, 2465, 2569, 2042, 2719],
    [2974, 1576],
    [2974, 1572],
    [2043, 2992, 2460, 1244, 1245],
    [2099, 2665, 1518, 2325, 1523, 2465, 2169, 2460, 2695, 973, 2476, 2843, 2736, 2677, 2681],
    [191, 2288],
    [2088, 2288, 2717, 1518, 1523, 2628],
    [..._classPrefix2, 2833, 1572, 2843, 993, 1934, 1345, 1418, 1415, 1286, 1288, 372, 376, 388, 353, 356],
    [..._classPrefix3, 2833, 1572, 2848, 993, 1934, 1345, 1286, 1288, 372, 376, 353, 356],
    [1518, 2741, 2045, 2050, 497, 499, 2760, 2848, 372, 376, 353, 356],
    [2569, 2328, 1518, 2741, 2045, 2050, 2843, 381, 376, 385, 394],
    [2310, 1519, 2075, 2979],
    [2450, 2310, 856, 2979, 685, 1575, 2834, 1574, 2845],
    [2081, 1575, 2842, 1576, 2848],
    [1518, 1523],
    [2646, 2631, 2608, 2490, 2834, 1568, 2845],
    [1824, 2741, 1000, 191, 2358, 976],
    [729, 2037, 2993, 1518, 1801, 2970, 1054, 2045, 2050, 2460, 1070, 1069, 497, 499, 973, 2845],
    [2631, 2646, 2858, 2833, 2845],
    [..._classPrefix1, 1586, 2686, 2583, 2518, 1001, 1012, 1939, 2868, 1576, 2843, 1380, 1381, 1282, 1468, 1272, 1455, 1360, 1364, 1361, 1362, 416, 417, 2967, 2316, 2146],
    [..._classPrefix0, 2970, 1586, 1001, 1012, 1939, 2843, 1381, 1282, 1468, 1272, 1455, 1360, 1364, 1361, 1362, 416, 417, 2632, 2841, 1570, 0, 8, 1816, 2686, 2641, 1379],
    [2974, 1570],
    [..._classPrefix2, 2843, 993, 1934, 1345, 1418, 1415, 1286, 1288, 372, 376, 388, 353, 356, 2841, 1570, 7],
    [..._classPrefix3, 2848, 993, 1934, 1345, 1286, 1288, 372, 376, 353, 356, 2841, 1570],
    [..._classPrefix0, 1586, 1001, 1012, 1939, 2843, 1381, 1282, 1468, 1272, 1455, 1360, 1364, 1361, 1362, 416, 417, 2632, 2841, 1570, 0, 8, 1816, 2686, 2641, 1379, 2967, 2316, 2146],
  ];
  static const List<int> _classPrefix0 = [2023, 2719, 2045, 2049, 2460, 1363, 2, 1, 345, 344, 418];
  static const List<int> _classPrefix1 = [..._classPrefix0, 1816];
  static const List<int> _classPrefix2 = [1518, 2970, 2741, 1054, 2719, 2045, 2049, 2465, 2858, 2460, 2307, 1527, 1601, 1606, 2694, 2631, 2661];
  static const List<int> _classPrefix3 = [1518, 2970, 2741, 1054, 2719, 2045, 1587, 2465, 2858, 2460, 2307, 2694, 2631, 2661];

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
