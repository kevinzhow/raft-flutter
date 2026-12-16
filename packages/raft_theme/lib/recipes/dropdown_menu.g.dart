// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `dropdownMenu`.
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
    [2719],
    [2043, 2992, 2460, 1244, 1245],
    [2099, 2137, 2465, 2460, 1518, 2319, 1523, 1582, 2695, 973, 2476, 2843, 2736, 2677, 2681],
    [..._classPrefix1, 1418, 1085, 1286, 1288, 497, 499, 353, 388, 1277],
    [..._classPrefix1, 1286, 1288, 497, 499, 353, 388, 1277],
    [..._classPrefix0, 1384, 1286, 1288, 497, 499, 353, 388, 1277],
    [2310, 1519, 2920, 2858],
    [2632, 2646, 2882, 2848, 2802],
    [1518, 2741, 1523, 2628, 2490],
    [2342],
    [2631, 2608, 2490, 1575, 2834, 1568, 2845],
    [2328, 1815, 2310, 2701, 993, 2475, 2737, 2030, 1573, 2861, 1574, 2845],
    [2328, 2023, 2317, 2050, 1582, 2628, 2802],
    [191, 2358, 1824, 1000, 976],
    [2569, 2328, 1518, 2741, 2045, 2050, 2760, 2843, 503],
    [2310, 1519, 2920],
  ];
  static const List<int> _classPrefix0 = [1518, 2970, 1054, 2719, 2045, 2858, 2460, 2307, 1587, 2694, 2631, 2661, 1575, 2833, 1572, 2843, 1934, 1345];
  static const List<int> _classPrefix1 = [..._classPrefix0, 1260];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
  ];
}
