// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `descriptionList`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `direction` axis of `descriptionList` (default `vertical`); `css` is the value as written in the raft-ui source.
enum RaftDescriptionListRecipeDirection {
  vertical('vertical'), horizontal('horizontal'), inline('inline');
  const RaftDescriptionListRecipeDirection(this.css); final String css;
}

/// Resolved slots of [RaftDescriptionListRecipe].
class RaftDescriptionListRecipeStyle {
  const RaftDescriptionListRecipeStyle({
    required this.root, required this.item, required this.term, required this.details});
  final RaftSlotStyle root, item, term, details;
  Map<String, RaftSlotStyle> get slots => {'root': root, 'item': item, 'term': term, 'details': details};
}

/// raft-ui recipe `descriptionList` (`dist/components/description-list/description-list.mjs`, index.mjs:12833).
///
/// Used by: DescriptionDetails, DescriptionItem, DescriptionList, DescriptionTerm.
abstract final class RaftDescriptionListRecipe {
  static const String recipeName = 'descriptionList';
  static const List<String> slotNames = ['root', 'item', 'term', 'details'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('direction', ['vertical', 'horizontal', 'inline'], 'vertical', false)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftDescriptionListRecipeStyle resolve({
    RaftDescriptionListRecipeDirection? direction, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([direction?.css], states, tokens);
    return RaftDescriptionListRecipeStyle(root: s[0], item: s[1], term: s[2], details: s[3]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2085],
    [279],
    [1522, 2049, 96, 2180, 1589, 1579, 2849, 1576, 2852],
    [2085, 1522, 2300, 2314, 1531, 2049, 1589, 1579, 2840, 2850],
    [2085, 2977, 1615, 2048, 408, 409, 407, 103, 314, 313, 315, 317, 311, 312, 1625, 1607, 1610, 310],
    [2085, 1522, 1531, 2048, 1608, 1612, 104, 108, 106, 105, 107, 311, 303, 316, 306, 307, 305, 304, 308, 309],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3], [4, 1, 2, 3], [5, 1, 2, 3],
  ];
}
