// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `contextMenu`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftContextMenuRecipe].
class RaftContextMenuRecipeStyle {
  const RaftContextMenuRecipeStyle({
    required this.trigger, required this.positioner, required this.content, required this.item,
    required this.radioItem, required this.submenuTrigger, required this.itemLabel, required this.footer,
    required this.pinnedFooter, required this.pinnedFooterSeparator, required this.label,
    required this.shortcut, required this.separator, required this.indicator});
  final RaftSlotStyle
    trigger, positioner, content, item, radioItem, submenuTrigger, itemLabel, footer, pinnedFooter,
    pinnedFooterSeparator, label, shortcut, separator, indicator;
  Map<String, RaftSlotStyle> get slots => {
    'trigger': trigger, 'positioner': positioner, 'content': content, 'item': item, 'radioItem': radioItem,
    'submenuTrigger': submenuTrigger, 'itemLabel': itemLabel, 'footer': footer, 'pinnedFooter': pinnedFooter,
    'pinnedFooterSeparator': pinnedFooterSeparator, 'label': label, 'shortcut': shortcut,
    'separator': separator, 'indicator': indicator};
}

/// raft-ui recipe `contextMenu` (`dist/components/context-menu/context-menu.mjs`, index.mjs:6648).
///
/// Used by: ContextMenuCheckboxItem, ContextMenuContent, ContextMenuFooter, ContextMenuItem, ContextMenuItemLabel, ContextMenuLabel, ContextMenuPinnedFooter, ContextMenuPopup, ContextMenuRadioItem, ContextMenuSeparator, ContextMenuShortcut, ContextMenuSubmenuTrigger, ContextMenuTrigger.
abstract final class RaftContextMenuRecipe {
  static const String recipeName = 'contextMenu';
  static const List<String> slotNames = [
    'trigger', 'positioner', 'content', 'item', 'radioItem', 'submenuTrigger', 'itemLabel', 'footer',
    'pinnedFooter', 'pinnedFooterSeparator', 'label', 'shortcut', 'separator', 'indicator'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftContextMenuRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftContextMenuRecipeStyle(
      trigger: s[0], positioner: s[1], content: s[2], item: s[3], radioItem: s[4], submenuTrigger: s[5],
      itemLabel: s[6], footer: s[7], pinnedFooter: s[8], pinnedFooterSeparator: s[9], label: s[10],
      shortcut: s[11], separator: s[12], indicator: s[13]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2726],
    [2047, 2999, 2464],
    [1522, 1527, 2089, 2141, 2469, 2464, 2323, 1586, 2702, 977, 2480, 2850, 2743, 2684, 2688],
    [..._classPrefix0, 1264, 1290, 1292, 499, 501, 355, 390, 1281],
    [..._classPrefix0, 1388, 1290, 1292, 499, 501, 355, 390, 1281],
    [2314, 1523, 2927, 2865],
    [2639, 2653, 2889, 2855, 2809],
    [1522, 2748, 1527, 2635, 2494],
    [2346],
    [2638, 2615, 2494, 1579, 2841, 1572, 2852],
    [2332, 1819, 2314, 2708, 997, 2479, 2744, 2034, 1577, 2868, 1578, 2852],
    [192, 2362, 1828, 1004, 980],
    [2573, 2332, 1522, 2748, 2049, 2054, 2767, 2850, 505],
  ];
  static const List<int> _classPrefix0 = [1522, 2977, 1058, 2726, 2049, 2865, 2464, 2311, 1591, 2701, 2638, 2668, 1579, 2840, 1576, 2850, 1938, 1349];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12],
  ];
}
