// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `inboxItemSkeleton`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftInboxItemSkeletonRecipe].
class RaftInboxItemSkeletonRecipeStyle {
  const RaftInboxItemSkeletonRecipeStyle({
    required this.list, required this.row, required this.leading, required this.line, required this.title,
    required this.bar, required this.contextBar, required this.titleBar, required this.bodyBar,
    required this.timestampBar});
  final RaftSlotStyle list, row, leading, line, title, bar, contextBar, titleBar, bodyBar, timestampBar;
  Map<String, RaftSlotStyle> get slots => {
    'list': list, 'row': row, 'leading': leading, 'line': line, 'title': title, 'bar': bar,
    'contextBar': contextBar, 'titleBar': titleBar, 'bodyBar': bodyBar, 'timestampBar': timestampBar};
}

/// raft-ui recipe `inboxItemSkeleton` (`dist/components/inbox-item/inbox-item-skeleton.recipe.mjs`, index.mjs:28249).
///
/// Used by: InboxItemSkeleton, InboxItemSkeletonList.
abstract final class RaftInboxItemSkeletonRecipe {
  static const String recipeName = 'inboxItemSkeleton';
  static const List<String> slotNames = [
    'list', 'row', 'leading', 'line', 'title', 'bar', 'contextBar', 'titleBar', 'bodyBar', 'timestampBar'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftInboxItemSkeletonRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftInboxItemSkeletonRecipeStyle(
      list: s[0], row: s[1], leading: s[2], line: s[3], title: s[4], bar: s[5], contextBar: s[6],
      titleBar: s[7], bodyBar: s[8], timestampBar: s[9]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1518, 2310, 1523, 1583],
    [578, 579, 577, 2421, 2422, 2420, 2426, 2427, 2425],
    [2779],
    [2310, 1519],
    [2511],
    [2022, 1807, 2170, 805],
    [2927],
    [2928],
    [2926],
    [2952],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
  ];
}
