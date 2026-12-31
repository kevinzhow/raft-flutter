// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `fitToolbar`.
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
    [1522, 2314, 2174, 1529, 2049, 1332, 1333, 1328, 1327, 1326],
    [1747, 1522, 2748, 1529, 2049, 1331, 1323],
    [1057, 1694],
    [1929, 1693],
    [1322, 1319, 2228, 1325, 1324, 2229, 1323],
    [1323],
    [1996, 1994, 2239, 2001, 1999, 2240],
    [1995, 2000],
    [1057, 1998],
    [1057, 1993],
    [1929, 1992],
    [1318, 1320, 1323],
    [],
    [2027],
    [1929, 1997],
    [1929, 1329],
    [1522, 2748, 2049, 1598],
    [1057],
    [1929, 2453, 1990, 2024],
    [2573, 2046, 733, 2040, 2893, 2755, 2469],
    [1929, 2314, 1523, 859, 2735, 1985],
    [2974, 2313, 1523, 859, 1991, 1986, 1987, 1988, 1989],
    [281, 2847],
    [1747, 2748, 1529, 2049, 1331, 1323, 1522],
    [2974, 2314, 1526],
    [1747, 1529, 2049, 1331, 1323, 1001, 2314, 2747, 1772, 858, 1330],
    [193, 197, 2966, 1598, 2720, 2088],
    [1522, 2978, 2049, 1598, 2636, 2651],
    [1747, 1529, 2049, 1331, 1323, 2314, 2747, 1772, 858, 1330, 1522],
    [193, 197, 1598, 2720, 2088, 2974, 2314, 1526],
    [1577, 2868],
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
