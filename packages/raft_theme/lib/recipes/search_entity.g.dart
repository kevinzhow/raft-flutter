// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `searchEntity`.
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

/// raft-ui recipe `searchEntity` (`dist/components/search/search-entity.recipe.mjs`, index.mjs:26910).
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
    [1522, 2314, 2977, 2049, 1592, 2865, 2708, 1004, 2850, 2309, 2666, 2082, 2672, 2047, 997, 2744, 2464, 531, 532, 533, 2212, 530, 2597, 2529, 908, 866, 931, 876, 884, 897, 909, 900, 912, 877, 2388, 2387, 2389, 2385, 2386, 1470, 1130, 1142, 1541, 1542],
    [2672, 1522, 2748],
    [1522, 2049, 2054, 2469, 2778, 2701, 956, 2855, 504],
    [733, 2026, 2748, 2680, 1034, 2782, 2697, 1005, 1022, 986, 2742],
    [2314, 1523, 1522, 1527, 1587],
    [1522, 2314, 2049, 1590],
    [2927, 1579, 2838, 1580, 2850, 1372],
    [1001, 2927, 2840, 2855, 1372],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7],
  ];
}
