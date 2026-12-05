// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `mobileNav`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftMobileNavRecipe].
class RaftMobileNavRecipeStyle {
  const RaftMobileNavRecipeStyle({required this.root, required this.item, required this.itemLabel});
  final RaftSlotStyle root, item, itemLabel;
  Map<String, RaftSlotStyle> get slots => {'root': root, 'item': item, 'itemLabel': itemLabel};
}

/// raft-ui recipe `mobileNav` (`dist/components/mobile-nav/mobile-nav.mjs`, index.mjs:7892).
///
/// Used by: MobileNavItem, MobileNavLabel, MobileNavRoot.
abstract final class RaftMobileNavRecipe {
  static const String recipeName = 'mobileNav';
  static const List<String> slotNames = ['root', 'item', 'itemLabel'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftMobileNavRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftMobileNavRecipeStyle(root: s[0], item: s[1], itemLabel: s[2]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1532, 2797, 1447, 1544, 809, 1928, 1504, 972, 966, 923, 2477, 2455, 2681, 568, 2177, 2344],
    [2511, 1908, 2579, 1926, 2322, 1400, 1398, 473, 1924, 2188, 1446, 1935, 1515, 952, 2473, 2454, 2348, 1498, 2656, 1499, 2681, 159, 162, 488, 489, 862, 823, 873, 856, 883, 821, 846, 880, 868, 835, 839, 841, 699, 1082, 1086, 1071, 1076, 1075, 1077, 1078, 1072, 2540, 1481],
    [2188, 2754, 2046],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2],
  ];
}
