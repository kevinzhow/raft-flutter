// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `dropdownMenu`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftDropdownMenuRecipe].
class RaftDropdownMenuRecipeStyle {
  const RaftDropdownMenuRecipeStyle({
    required this.trigger, required this.positioner, required this.content, required this.item,
    required this.radioItem, required this.submenuTrigger, required this.itemLabel, required this.footer,
    required this.pinnedFooter, required this.pinnedFooterSeparator, required this.label,
    required this.shortcut, required this.itemCount, required this.separator, required this.indicator,
    required this.radioLabel});
  final RaftSlotStyle
    trigger, positioner, content, item, radioItem, submenuTrigger, itemLabel, footer, pinnedFooter,
    pinnedFooterSeparator, label, shortcut, itemCount, separator, indicator, radioLabel;
  Map<String, RaftSlotStyle> get slots => {
    'trigger': trigger, 'positioner': positioner, 'content': content, 'item': item, 'radioItem': radioItem,
    'submenuTrigger': submenuTrigger, 'itemLabel': itemLabel, 'footer': footer, 'pinnedFooter': pinnedFooter,
    'pinnedFooterSeparator': pinnedFooterSeparator, 'label': label, 'shortcut': shortcut,
    'itemCount': itemCount, 'separator': separator, 'indicator': indicator, 'radioLabel': radioLabel};
}

/// raft-ui recipe `dropdownMenu` (`dist/components/dropdown-menu/dropdown-menu.mjs`, index.mjs:7145).
///
/// Used by: DropdownMenuCheckboxItem, DropdownMenuContent, DropdownMenuFooter, DropdownMenuItem, DropdownMenuItemCount, DropdownMenuItemLabel, DropdownMenuLabel, DropdownMenuLinkItem, DropdownMenuPinnedFooter, DropdownMenuPopup, DropdownMenuRadioItem, DropdownMenuSeparator, DropdownMenuShortcut, DropdownMenuSubmenuTrigger, DropdownMenuTrigger, MessageReactionPickerContent.
abstract final class RaftDropdownMenuRecipe {
  static const String recipeName = 'dropdownMenu';
  static const List<String> slotNames = [
    'trigger', 'positioner', 'content', 'item', 'radioItem', 'submenuTrigger', 'itemLabel', 'footer',
    'pinnedFooter', 'pinnedFooterSeparator', 'label', 'shortcut', 'itemCount', 'separator', 'indicator',
    'radioLabel'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftDropdownMenuRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftDropdownMenuRecipeStyle(
      trigger: s[0], positioner: s[1], content: s[2], item: s[3], radioItem: s[4], submenuTrigger: s[5],
      itemLabel: s[6], footer: s[7], pinnedFooter: s[8], pinnedFooterSeparator: s[9], label: s[10],
      shortcut: s[11], itemCount: s[12], separator: s[13], indicator: s[14], radioLabel: s[15]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2726],
    [2047, 2999, 2464, 1248, 1249],
    [2103, 2141, 2469, 2464, 1522, 2323, 1527, 1586, 2702, 977, 2480, 2850, 2743, 2684, 2688],
    [..._classPrefix1, 1422, 1089, 1290, 1292, 499, 501, 355, 390, 1281],
    [..._classPrefix1, 1290, 1292, 499, 501, 355, 390, 1281],
    [..._classPrefix0, 1388, 1290, 1292, 499, 501, 355, 390, 1281],
    [2314, 1523, 2927, 2865],
    [2639, 2653, 2889, 2855, 2809],
    [1522, 2748, 1527, 2635, 2494],
    [2346],
    [2638, 2615, 2494, 1579, 2841, 1572, 2852],
    [2332, 1819, 2314, 2708, 997, 2479, 2744, 2034, 1577, 2868, 1578, 2852],
    [2332, 2027, 2321, 2054, 1586, 2635, 2809],
    [192, 2362, 1828, 1004, 980],
    [2573, 2332, 1522, 2748, 2049, 2054, 2767, 2850, 505],
    [2314, 1523, 2927],
  ];
  static const List<int> _classPrefix0 = [1522, 2977, 1058, 2726, 2049, 2865, 2464, 2311, 1591, 2701, 2638, 2668, 1579, 2840, 1576, 2850, 1938, 1349];
  static const List<int> _classPrefix1 = [..._classPrefix0, 1264];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
  ];
}
