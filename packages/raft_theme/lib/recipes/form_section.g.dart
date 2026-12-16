// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `formSection`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftFormSectionRecipe].
class RaftFormSectionRecipeStyle {
  const RaftFormSectionRecipeStyle({
    required this.root, required this.head, required this.titleRow, required this.title,
    required this.description});
  final RaftSlotStyle root, head, titleRow, title, description;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'head': head, 'titleRow': titleRow, 'title': title, 'description': description};
}

/// raft-ui recipe `formSection` (`dist/components/form-section/form-section.mjs`, index.mjs:3921).
///
/// Used by: FormSection.
abstract final class RaftFormSectionRecipe {
  static const String recipeName = 'formSection';
  static const List<String> slotNames = ['root', 'head', 'titleRow', 'title', 'description'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftFormSectionRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftFormSectionRecipeStyle(root: s[0], head: s[1], titleRow: s[2], title: s[3], description: s[4]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1518, 1523, 1580, 2658, 1512, 679, 678],
    [1518, 2310, 1523, 1583],
    [1518, 2310, 2045, 1586],
    [2081, 2310, 1519, 1575, 2842, 1568, 2848],
    [2081, 1575, 2842, 2845],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4],
  ];
}
