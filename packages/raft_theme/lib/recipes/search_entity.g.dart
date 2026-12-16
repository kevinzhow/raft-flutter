// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `searchEntity`.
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

/// raft-ui recipe `searchEntity` (`dist/components/search/search-entity.recipe.mjs`, index.mjs:26905).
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
    [1518, 2310, 2970, 2045, 1588, 2858, 2701, 1000, 2843, 2305, 2659, 2078, 2665, 2043, 993, 2737, 2460, 529, 530, 531, 2208, 528, 2590, 2525, 904, 862, 927, 872, 880, 893, 905, 896, 908, 873, 2384, 2383, 2385, 2381, 2382, 1466, 1126, 1138, 1537, 1538],
    [2665, 1518, 2741],
    [1518, 2045, 2050, 2465, 2771, 2694, 952, 2848, 502],
    [729, 2022, 2741, 2673, 1030, 2775, 2690, 1001, 1018, 982, 2735],
    [2310, 1519, 1518, 1523, 1583],
    [1518, 2310, 2045, 1586],
    [2920, 1575, 2831, 1576, 2843, 1368],
    [997, 2920, 2833, 2848, 1368],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7],
  ];
}
