// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `listRowSkeleton`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftListRowSkeletonRecipe].
class RaftListRowSkeletonRecipeStyle {
  const RaftListRowSkeletonRecipeStyle({
    required this.row, required this.avatar, required this.icon, required this.bar, required this.titleBar,
    required this.descriptionBar, required this.metaBar});
  final RaftSlotStyle row, avatar, icon, bar, titleBar, descriptionBar, metaBar;
  Map<String, RaftSlotStyle> get slots => {
    'row': row, 'avatar': avatar, 'icon': icon, 'bar': bar, 'titleBar': titleBar,
    'descriptionBar': descriptionBar, 'metaBar': metaBar};
}

/// raft-ui recipe `listRowSkeleton` (`dist/components/list-row/list-row-skeleton.mjs`, index.mjs:28336).
///
/// Used by: ListRowSkeleton.
abstract final class RaftListRowSkeletonRecipe {
  static const String recipeName = 'listRowSkeleton';
  static const List<String> slotNames = [
    'row', 'avatar', 'icon', 'bar', 'titleBar', 'descriptionBar', 'metaBar'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftListRowSkeletonRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftListRowSkeletonRecipeStyle(
      row: s[0], avatar: s[1], icon: s[2], bar: s[3], titleBar: s[4], descriptionBar: s[5], metaBar: s[6]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [588, 587, 2424, 2423, 2429, 2428],
    [2779, 2741],
    [2762, 2741],
    [2022, 1807, 2170, 805],
    [2930],
    [2929],
    [2952],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6],
  ];
}
