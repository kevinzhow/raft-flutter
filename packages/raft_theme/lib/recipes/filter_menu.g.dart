// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `filterMenu`.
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

/// raft-ui recipe `filterMenu` (`dist/components/filter-menu/filter-menu.mjs`, index.mjs:31755).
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
    [2103, 2955],
    [2103, 2956],
    [1522, 2292, 1523, 1527],
    [2852],
    [2292, 1523],
    [2292, 1523, 2464],
    [2314, 1523, 2927],
    [1522, 2748, 2049, 2855],
    [2748, 2852],
    [2766, 2748, 2798],
    [189],
    [1522, 2301, 2314, 2049, 2053, 1590],
    [1522, 2301, 2314, 2049, 1588],
    [2464],
    [1522, 2292, 1527, 2637, 2495],
    [1522, 1527, 2650],
    [1522, 2977, 2049, 2865, 2464, 2294, 1591, 2701, 2639, 2653, 1579, 2838, 1576, 2850, 739, 1544, 1545, 488, 501],
    [2294],
    [1522, 2748, 2049, 374, 378, 354, 358],
    [2314, 2162, 2927, 2840, 1578, 2852],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19],
  ];
}
