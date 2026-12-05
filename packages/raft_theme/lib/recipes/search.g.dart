// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `search`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftSearchRecipe].
class RaftSearchRecipeStyle {
  const RaftSearchRecipeStyle({
    required this.frame, required this.filtersRow, required this.viewport, required this.summary,
    required this.section, required this.sectionHeading, required this.list});
  final RaftSlotStyle frame, filtersRow, viewport, summary, section, sectionHeading, list;
  Map<String, RaftSlotStyle> get slots => {
    'frame': frame, 'filtersRow': filtersRow, 'viewport': viewport, 'summary': summary, 'section': section,
    'sectionHeading': sectionHeading, 'list': list};
}

/// raft-ui recipe `search` (`dist/components/search/search.recipe.mjs`, index.mjs:26001).
///
/// Used by: SearchResultsList, SearchResultsSection, SearchResultsSectionHeading, SearchResultsSummary, SearchShellFilters, SearchShellRoot, SearchShellViewport.
abstract final class RaftSearchRecipe {
  static const String recipeName = 'search';
  static const List<String> slotNames = [
    'frame', 'filtersRow', 'viewport', 'summary', 'section', 'sectionHeading', 'list'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftSearchRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftSearchRecipeStyle(
      frame: s[0], filtersRow: s[1], viewport: s[2], summary: s[3], section: s[4], sectionHeading: s[5],
      list: s[6]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1442, 1730, 2166, 1443, 1446, 922, 2679, 508, 2085],
    [2579, 954, 966, 922, 2469, 2495, 2139],
    [2166, 1443, 2340, 922, 2473, 2453, 2353],
    [949, 2052, 2471, 2456, 1498, 2678, 2681],
    [2052],
    [2493, 1442, 1926, 1508, 2471, 2458, 2348, 1498, 2678, 1491, 2681],
    [1442, 1446, 1505, 2493],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6],
  ];
}
