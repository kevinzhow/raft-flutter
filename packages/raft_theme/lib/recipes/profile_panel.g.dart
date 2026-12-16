// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `profilePanel`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftProfilePanelRecipe].
class RaftProfilePanelRecipeStyle {
  const RaftProfilePanelRecipeStyle({
    required this.root, required this.header, required this.headerContent, required this.section});
  final RaftSlotStyle root, header, headerContent, section;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'header': header, 'headerContent': headerContent, 'section': section};
}

/// raft-ui recipe `profilePanel` (`dist/components/profile-panel/profile-panel.recipe.mjs`, index.mjs:22261).
///
/// Used by: ProfilePanel, ProfilePanelHeader, ProfilePanelHeaderContent, ProfilePanelSection.
abstract final class RaftProfilePanelRecipe {
  static const String recipeName = 'profilePanel';
  static const List<String> slotNames = ['root', 'header', 'headerContent', 'section'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftProfilePanelRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftProfilePanelRecipeStyle(root: s[0], header: s[1], headerContent: s[2], section: s[3]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1518, 1822, 2288, 2310, 1519, 1523, 598, 2665, 968, 1575, 2843],
    [],
    [2048, 1582],
    [1013, 2624, 2650],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3],
  ];
}
