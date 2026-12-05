// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `appLinkCard`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftAppLinkCardRecipe].
class RaftAppLinkCardRecipeStyle {
  const RaftAppLinkCardRecipeStyle({
    required this.root, required this.badgeFill, required this.placeholderLine,
    required this.placeholderButton});
  final RaftSlotStyle root, badgeFill, placeholderLine, placeholderButton;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'badgeFill': badgeFill, 'placeholderLine': placeholderLine,
    'placeholderButton': placeholderButton};
}

/// raft-ui recipe `appLinkCard` (`dist/components/app-link-card/app-link-card.mjs`, index.mjs:27973).
///
/// Used by: AppLinkCard, AppLinkCardBadge, AppLinkCardPlaceholder.
abstract final class RaftAppLinkCardRecipe {
  static const String recipeName = 'appLinkCard';
  static const List<String> slotNames = ['root', 'badgeFill', 'placeholderLine', 'placeholderButton'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftAppLinkCardRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftAppLinkCardRecipeStyle(
      root: s[0], badgeFill: s[1], placeholderLine: s[2], placeholderButton: s[3]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1442, 1446, 2231, 1434, 1939],
    [2275, 2278, 2276, 499, 1011, 2277],
    [1442, 1731, 1926],
    [1728, 2773, 2540],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3],
  ];
}
