// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `resizable`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftResizableRecipe].
class RaftResizableRecipeStyle {
  const RaftResizableRecipeStyle({required this.group, required this.panel, required this.handle});
  final RaftSlotStyle group, panel, handle;
  Map<String, RaftSlotStyle> get slots => {'group': group, 'panel': panel, 'handle': handle};
}

/// raft-ui recipe `resizable` (`dist/components/resizable/resizable.recipe.mjs`, index.mjs:22000).
///
/// Used by: ResizableGroup, ResizableHandle, ResizablePanel.
abstract final class RaftResizableRecipe {
  static const String recipeName = 'resizable';
  static const List<String> slotNames = ['group', 'panel', 'handle'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftResizableRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftResizableRecipeStyle(group: s[0], panel: s[1], handle: s[2]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1522, 2789, 2292, 2314, 1124],
    [2292, 2314],
    [2676, 2992, 1059, 2904, 2726, 2672, 186, 1522, 2949, 2748, 2049, 2054, 2539, 2571, 908, 866, 884, 1555, 1534, 1537, 1535, 1112, 1122, 1121, 1123, 1117, 2554, 2556, 2555, 997, 920, 863, 891, 929, 925, 917, 874, 1936, 1145, 1543, 1540, 1536, 1113, 1115, 1114, 1116, 1120],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2],
  ];
}
