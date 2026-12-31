// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `search`.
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

/// raft-ui recipe `search` (`dist/components/search/search.recipe.mjs`, index.mjs:26808).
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
    [1522, 1826, 2292, 1523, 1527, 972, 2850, 536, 2213],
    [2748, 1006, 1018, 972, 2629, 2655, 2267],
    [2292, 1523, 2484, 972, 2633, 2612, 2497],
    [1001, 2180, 2631, 2615, 1579, 2849, 2852],
    [2180],
    [2653, 1522, 2049, 1590, 2631, 2617, 2492, 1579, 2849, 1572, 2852],
    [1522, 1527, 1587, 2653],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6],
  ];
}
