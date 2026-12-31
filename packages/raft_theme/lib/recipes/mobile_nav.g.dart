// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `mobileNav`.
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

/// raft-ui recipe `mobileNav` (`dist/components/mobile-nav/mobile-nav.mjs`, index.mjs:8061).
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
    [1615, 2977, 1528, 1628, 852, 2051, 1586, 1024, 1018, 973, 2637, 2614, 2852, 599, 2303, 2488],
    [2672, 2027, 2748, 2049, 2464, 2726, 1478, 1476, 501, 2047, 2314, 1527, 2058, 1597, 1004, 2633, 2613, 2492, 1579, 2826, 1580, 2852, 172, 176, 516, 517, 908, 866, 920, 902, 930, 864, 889, 927, 915, 878, 882, 884, 735, 1138, 1143, 1127, 1132, 1131, 1133, 1134, 1128, 2703, 1562],
    [2314, 2927, 2174],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2],
  ];
}
