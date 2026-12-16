// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `mobileNav`.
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
    [1611, 2970, 1524, 1624, 848, 2047, 1582, 1020, 1014, 969, 2630, 2607, 2845, 597, 2299, 2484],
    [2665, 2023, 2741, 2045, 2460, 2719, 1474, 1472, 499, 2043, 2310, 1523, 2054, 1593, 1000, 2626, 2606, 2488, 1575, 2819, 1576, 2845, 171, 175, 514, 515, 904, 862, 916, 898, 926, 860, 885, 923, 911, 874, 878, 880, 731, 1134, 1139, 1123, 1128, 1127, 1129, 1130, 1124, 2696, 1558],
    [2310, 2920, 2170],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2],
  ];
}
