// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `search`.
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

/// raft-ui recipe `search` (`dist/components/search/search.recipe.mjs`, index.mjs:26803).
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
    [1518, 1822, 2288, 1519, 1523, 968, 2843, 534, 2209],
    [2741, 1002, 1014, 968, 2622, 2648, 2263],
    [2288, 1519, 2480, 968, 2626, 2605, 2493],
    [997, 2176, 2624, 2608, 1575, 2842, 2845],
    [2176],
    [2646, 1518, 2045, 1586, 2624, 2610, 2488, 1575, 2842, 1568, 2845],
    [1518, 1523, 1583, 2646],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6],
  ];
}
