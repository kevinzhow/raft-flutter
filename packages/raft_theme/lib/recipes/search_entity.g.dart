// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `searchEntity`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftSearchEntityRecipe].
class RaftSearchEntityRecipeStyle {
  const RaftSearchEntityRecipeStyle({
    required this.entity, required this.entityLeading, required this.entityIcon, required this.entityActivity,
    required this.entityContent, required this.entityHeader, required this.entityTitle,
    required this.entityDescription});
  final RaftSlotStyle
    entity, entityLeading, entityIcon, entityActivity, entityContent, entityHeader, entityTitle,
    entityDescription;
  Map<String, RaftSlotStyle> get slots => {
    'entity': entity, 'entityLeading': entityLeading, 'entityIcon': entityIcon,
    'entityActivity': entityActivity, 'entityContent': entityContent, 'entityHeader': entityHeader,
    'entityTitle': entityTitle, 'entityDescription': entityDescription};
}

/// raft-ui recipe `searchEntity` (`dist/components/search/search-entity.recipe.mjs`, index.mjs:26103).
///
/// Used by: SearchEntityResult, SearchEntityResultActivity, SearchEntityResultContent, SearchEntityResultHeader, SearchEntityResultIcon, SearchEntityResultLeading, SearchEntityResultSubtitle, SearchEntityResultTitle.
abstract final class RaftSearchEntityRecipe {
  static const String recipeName = 'searchEntity';
  static const List<String> slotNames = [
    'entity', 'entityLeading', 'entityIcon', 'entityActivity', 'entityContent', 'entityHeader', 'entityTitle',
    'entityDescription'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftSearchEntityRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftSearchEntityRecipeStyle(
      entity: s[0], entityLeading: s[1], entityIcon: s[2], entityActivity: s[3], entityContent: s[4],
      entityHeader: s[5], entityTitle: s[6], entityDescription: s[7]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1442, 2188, 2797, 1926, 1510, 2694, 2545, 952, 2679, 2183, 2506, 1959, 2511, 1924, 945, 2577, 2322, 503, 504, 505, 2084, 502, 2440, 2382, 862, 823, 884, 833, 841, 852, 863, 854, 866, 834, 2255, 2254, 2252, 2253, 1392, 1074, 1460, 1461],
    [2511, 1442, 2579],
    [1442, 1926, 1931, 2327, 2609, 2538, 907, 2684, 476],
    [697, 1907, 2579, 2519, 982, 2613, 2534, 953, 970, 935, 2575],
    [2188, 1443, 1442, 1446, 1505],
    [1442, 2188, 1926, 1508],
    [2754, 1498, 2667, 1499, 2679, 1299],
    [949, 2754, 2669, 2684, 1299],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7],
  ];
}
