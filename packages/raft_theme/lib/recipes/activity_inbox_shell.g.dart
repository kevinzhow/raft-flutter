// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `activityInboxShell`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftActivityInboxShellRecipe].
class RaftActivityInboxShellRecipeStyle {
  const RaftActivityInboxShellRecipeStyle({
    required this.panel, required this.frame, required this.viewport, required this.loadingMore});
  final RaftSlotStyle panel, frame, viewport, loadingMore;
  Map<String, RaftSlotStyle> get slots => {
    'panel': panel, 'frame': frame, 'viewport': viewport, 'loadingMore': loadingMore};
}

/// raft-ui recipe `activityInboxShell` (`dist/components/activity-inbox/activity-inbox-shell.recipe.mjs`, index.mjs:25381).
///
/// Used by: ActivityInboxLoadingMore, ActivityInboxPanel, ActivityInboxViewport.
abstract final class RaftActivityInboxShellRecipe {
  static const String recipeName = 'activityInboxShell';
  static const List<String> slotNames = ['panel', 'frame', 'viewport', 'loadingMore'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftActivityInboxShellRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftActivityInboxShellRecipeStyle(panel: s[0], frame: s[1], viewport: s[2], loadingMore: s[3]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1442, 1730, 2166, 1443, 1446, 2327, 922, 1498, 2679, 508, 2085],
    [2166, 1443],
    [2511, 1442, 2166, 1443, 1446, 1505, 160, 2322, 1481, 922, 2473, 2456, 2358],
    [2495, 2672, 2670, 2681],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3],
  ];
}
