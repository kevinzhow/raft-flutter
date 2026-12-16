// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `fitToolbar`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftFitToolbarRecipe].
class RaftFitToolbarRecipeStyle {
  const RaftFitToolbarRecipeStyle({
    required this.root, required this.group, required this.full, required this.short, required this.button,
    required this.split, required this.splitMain, required this.label, required this.icon,
    required this.fullIcon, required this.collapsedIcon, required this.picker, required this.pickerValue,
    required this.chevron, required this.plus, required this.more, required this.scroller,
    required this.scrollContent, required this.end, required this.search, required this.searchButton,
    required this.searchSizer, required this.searchSpacer, required this.searchField,
    required this.searchInput});
  final RaftSlotStyle
    root, group, full, short, button, split, splitMain, label, icon, fullIcon, collapsedIcon, picker,
    pickerValue, chevron, plus, more, scroller, scrollContent, end, search, searchButton, searchSizer,
    searchSpacer, searchField, searchInput;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'group': group, 'full': full, 'short': short, 'button': button, 'split': split,
    'splitMain': splitMain, 'label': label, 'icon': icon, 'fullIcon': fullIcon,
    'collapsedIcon': collapsedIcon, 'picker': picker, 'pickerValue': pickerValue, 'chevron': chevron,
    'plus': plus, 'more': more, 'scroller': scroller, 'scrollContent': scrollContent, 'end': end,
    'search': search, 'searchButton': searchButton, 'searchSizer': searchSizer, 'searchSpacer': searchSpacer,
    'searchField': searchField, 'searchInput': searchInput};
}

/// raft-ui recipe `fitToolbar` (`dist/components/fit-toolbar/fit-toolbar.recipe.mjs`, index.mjs:11067).
///
/// Used by: FitToolbar, FitToolbarButton, FitToolbarGroup, FitToolbarMore, FitToolbarPicker, FitToolbarSearch, FitToolbarSplitButton.
abstract final class RaftFitToolbarRecipe {
  static const String recipeName = 'fitToolbar';
  static const List<String> slotNames = [
    'root', 'group', 'full', 'short', 'button', 'split', 'splitMain', 'label', 'icon', 'fullIcon',
    'collapsedIcon', 'picker', 'pickerValue', 'chevron', 'plus', 'more', 'scroller', 'scrollContent', 'end',
    'search', 'searchButton', 'searchSizer', 'searchSpacer', 'searchField', 'searchInput'
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('count', ['true', 'false'], null, true),
    RaftRecipeAxis('scroll', ['true', 'false'], null, true),
    RaftRecipeAxis('pinned', ['true', 'false'], null, true)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftFitToolbarRecipeStyle resolve({
    bool? count, bool? scroll, bool? pinned, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([count?.toString(), scroll?.toString(), pinned?.toString()], states, tokens);
    return RaftFitToolbarRecipeStyle(
      root: s[0], group: s[1], full: s[2], short: s[3], button: s[4], split: s[5], splitMain: s[6],
      label: s[7], icon: s[8], fullIcon: s[9], collapsedIcon: s[10], picker: s[11], pickerValue: s[12],
      chevron: s[13], plus: s[14], more: s[15], scroller: s[16], scrollContent: s[17], end: s[18],
      search: s[19], searchButton: s[20], searchSizer: s[21], searchSpacer: s[22], searchField: s[23],
      searchInput: s[24]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1518, 2310, 2170, 1525, 2045, 1328, 1329, 1324, 1323, 1322],
    [1743, 1518, 2741, 1525, 2045, 1327, 1319],
    [1053, 1690],
    [1925, 1689],
    [1318, 1315, 2224, 1321, 1320, 2225, 1319],
    [1319],
    [1992, 1990, 2235, 1997, 1995, 2236],
    [1991, 1996],
    [1053, 1994],
    [1053, 1989],
    [1925, 1988],
    [1314, 1316, 1319],
    [],
    [2023],
    [1925, 1993],
    [1925, 1325],
    [1518, 2741, 2045, 1594],
    [1053],
    [1925, 2449, 1986, 2020],
    [2569, 2042, 729, 2036, 2886, 2748, 2465],
    [1925, 2310, 1519, 855, 2728, 1981],
    [2967, 2309, 1519, 855, 1987, 1982, 1983, 1984, 1985],
    [280, 2840],
    [1743, 2741, 1525, 2045, 1327, 1319, 1518],
    [2967, 2310, 1522],
    [1743, 1525, 2045, 1327, 1319, 997, 2310, 2740, 1768, 854, 1326],
    [192, 196, 2959, 1594, 2713, 2084],
    [1518, 2971, 2045, 1594, 2629, 2644],
    [1743, 1525, 2045, 1327, 1319, 2310, 2740, 1768, 854, 1326, 1518],
    [192, 196, 1594, 2713, 2084, 2967, 2310, 1522],
    [1573, 2861],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    ..._combinationBlock1,
    ..._combinationBlock2,
    [0, 25, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 30, 13, 14, 15, 26, 27, 16, 17, 18, 19, 20, 21, 22],
    [0, 28, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 30, 13, 14, 15, 29, 27, 16, 17, 18, 19, 20, 21, 22],
    [0, 25, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 30, 13, 14, 15, 26, 27, 16, 17, 18, 19, 20, 21, 22],
    ..._combinationBlock2,
    ..._combinationBlock1,
  ];

  static const List<List<int>> _combinationBlock0 = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 12, 12, 16, 17, 18, 19, 20, 21, 22],
    [0, 23, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 24, 12, 16, 17, 18, 19, 20, 21, 22],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 12, 12, 16, 17, 18, 19, 20, 21, 22],
  ];

  static const List<List<int>> _combinationBlock1 = [
    ..._combinationBlock0,
    [0, 25, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 26, 27, 16, 17, 18, 19, 20, 21, 22],
    [0, 28, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 29, 27, 16, 17, 18, 19, 20, 21, 22],
    [0, 25, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 26, 27, 16, 17, 18, 19, 20, 21, 22],
    ..._combinationBlock0,
  ];

  static const List<List<int>> _combinationBlock2 = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 30, 13, 14, 15, 12, 12, 16, 17, 18, 19, 20, 21, 22],
    [0, 23, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 30, 13, 14, 15, 24, 12, 16, 17, 18, 19, 20, 21, 22],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 30, 13, 14, 15, 12, 12, 16, 17, 18, 19, 20, 21, 22],
  ];
}
