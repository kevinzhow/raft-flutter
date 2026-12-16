// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `filterMenu`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftFilterMenuRecipe].
class RaftFilterMenuRecipeStyle {
  const RaftFilterMenuRecipeStyle({
    required this.popup, required this.valuesPopup, required this.pane, required this.searchIcon,
    required this.listFrame, required this.list, required this.rowText, required this.rowLead,
    required this.chevron, required this.check, required this.sheetBack, required this.sheetHead,
    required this.sheetTitle, required this.sheetTitleText, required this.sheetBody, required this.sheetRows,
    required this.sheetRow, required this.sheetOption, required this.chipIcon, required this.sheetRowValue});
  final RaftSlotStyle
    popup, valuesPopup, pane, searchIcon, listFrame, list, rowText, rowLead, chevron, check, sheetBack,
    sheetHead, sheetTitle, sheetTitleText, sheetBody, sheetRows, sheetRow, sheetOption, chipIcon,
    sheetRowValue;
  Map<String, RaftSlotStyle> get slots => {
    'popup': popup, 'valuesPopup': valuesPopup, 'pane': pane, 'searchIcon': searchIcon,
    'listFrame': listFrame, 'list': list, 'rowText': rowText, 'rowLead': rowLead, 'chevron': chevron,
    'check': check, 'sheetBack': sheetBack, 'sheetHead': sheetHead, 'sheetTitle': sheetTitle,
    'sheetTitleText': sheetTitleText, 'sheetBody': sheetBody, 'sheetRows': sheetRows, 'sheetRow': sheetRow,
    'sheetOption': sheetOption, 'chipIcon': chipIcon, 'sheetRowValue': sheetRowValue};
}

/// raft-ui recipe `filterMenu` (`dist/components/filter-menu/filter-menu.mjs`, index.mjs:31750).
///
/// Used by: FilterMenu, FilterMenuButton, FilterMenuChips.
abstract final class RaftFilterMenuRecipe {
  static const String recipeName = 'filterMenu';
  static const List<String> slotNames = [
    'popup', 'valuesPopup', 'pane', 'searchIcon', 'listFrame', 'list', 'rowText', 'rowLead', 'chevron',
    'check', 'sheetBack', 'sheetHead', 'sheetTitle', 'sheetTitleText', 'sheetBody', 'sheetRows', 'sheetRow',
    'sheetOption', 'chipIcon', 'sheetRowValue'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftFilterMenuRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftFilterMenuRecipeStyle(
      popup: s[0], valuesPopup: s[1], pane: s[2], searchIcon: s[3], listFrame: s[4], list: s[5],
      rowText: s[6], rowLead: s[7], chevron: s[8], check: s[9], sheetBack: s[10], sheetHead: s[11],
      sheetTitle: s[12], sheetTitleText: s[13], sheetBody: s[14], sheetRows: s[15], sheetRow: s[16],
      sheetOption: s[17], chipIcon: s[18], sheetRowValue: s[19]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2099, 2948],
    [2099, 2949],
    [1518, 2288, 1519, 1523],
    [2845],
    [2288, 1519],
    [2288, 1519, 2460],
    [2310, 1519, 2920],
    [1518, 2741, 2045, 2848],
    [2741, 2845],
    [2759, 2741, 2791],
    [188],
    [1518, 2297, 2310, 2045, 2049, 1586],
    [1518, 2297, 2310, 2045, 1584],
    [2460],
    [1518, 2288, 1523, 2630, 2491],
    [1518, 1523, 2643],
    [1518, 2970, 2045, 2858, 2460, 2290, 1587, 2694, 2632, 2646, 1575, 2831, 1572, 2843, 735, 1540, 1541, 486, 499],
    [2290],
    [1518, 2741, 2045, 372, 376, 352, 356],
    [2310, 2158, 2920, 2833, 1574, 2845],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19],
  ];
}
