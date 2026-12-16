// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `descriptionList`.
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
    [2081],
    [278],
    [1518, 2045, 96, 2176, 1585, 1575, 2842, 1572, 2845],
    [2081, 1518, 2296, 2310, 1527, 2045, 1585, 1575, 2833, 2843],
    [2081, 2970, 1611, 2044, 406, 407, 405, 102, 312, 311, 313, 315, 309, 310, 1621, 1603, 1606, 308],
    [2081, 1518, 1527, 2044, 1604, 1608, 103, 107, 105, 104, 106, 309, 301, 314, 304, 305, 303, 302, 306, 307],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3], [4, 1, 2, 3], [5, 1, 2, 3],
  ];
}
