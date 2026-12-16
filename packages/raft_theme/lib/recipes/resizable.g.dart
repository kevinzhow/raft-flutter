// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `resizable`.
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

/// raft-ui recipe `resizable` (`dist/components/resizable/resizable.recipe.mjs`, index.mjs:21995).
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
    [1518, 2782, 2288, 2310, 1120],
    [2288, 2310],
    [2669, 2985, 1055, 2897, 2719, 2665, 185, 1518, 2942, 2741, 2045, 2050, 2535, 2567, 904, 862, 880, 1551, 1530, 1533, 1531, 1108, 1118, 1117, 1119, 1113, 2550, 2552, 2551, 993, 916, 859, 887, 925, 921, 913, 870, 1932, 1141, 1539, 1536, 1532, 1109, 1111, 1110, 1112, 1116],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2],
  ];
}
