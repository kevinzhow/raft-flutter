// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `contextMenu`.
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
    [2719],
    [2043, 2992, 2460],
    [1518, 1523, 2085, 2137, 2465, 2460, 2319, 1582, 2695, 973, 2476, 2843, 2736, 2677, 2681],
    [..._classPrefix0, 1260, 1286, 1288, 497, 499, 353, 388, 1277],
    [..._classPrefix0, 1384, 1286, 1288, 497, 499, 353, 388, 1277],
    [2310, 1519, 2920, 2858],
    [2632, 2646, 2882, 2848, 2802],
    [1518, 2741, 1523, 2628, 2490],
    [2342],
    [2631, 2608, 2490, 1575, 2834, 1568, 2845],
    [2328, 1815, 2310, 2701, 993, 2475, 2737, 2030, 1573, 2861, 1574, 2845],
    [191, 2358, 1824, 1000, 976],
    [2569, 2328, 1518, 2741, 2045, 2050, 2760, 2843, 503],
  ];
  static const List<int> _classPrefix0 = [1518, 2970, 1054, 2719, 2045, 2858, 2460, 2307, 1587, 2694, 2631, 2661, 1575, 2833, 1572, 2843, 1934, 1345];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12],
  ];
}
