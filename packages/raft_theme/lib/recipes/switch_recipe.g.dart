// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `switchRecipe`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftSwitchRecipe].
class RaftSwitchRecipeStyle {
  const RaftSwitchRecipeStyle({required this.root, required this.thumb});
  final RaftSlotStyle root, thumb;
  Map<String, RaftSlotStyle> get slots => {'root': root, 'thumb': thumb};
}

/// raft-ui recipe `switchRecipe` (`dist/components/switch/switch.mjs`, index.mjs:10644).
///
/// Used by: Switch, SwitchThumb.
abstract final class RaftSwitchRecipe {
  static const String recipeName = 'switchRecipe';
  static const List<String> slotNames = ['root', 'thumb'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftSwitchRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftSwitchRecipeStyle(root: s[0], thumb: s[1]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2511, 1908, 2579, 2732, 1926, 2322, 2740, 1416, 2211, 2257, 1219, 729, 719, 725, 735, 1478, 1480, 1692, 2765, 2543, 953, 967, 907, 2342, 1405, 1192, 1190, 1200, 1201, 1477, 1479, 1481, 1218, 1216, 1195, 1193, 1196],
    [2418, 949, 2751, 1416, 2211, 2615, 2543, 923, 2571, 1205, 1407, 1417, 1191, 1202, 1216, 1224, 1194, 1197],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1],
  ];
}
