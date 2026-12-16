// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `tagFilter`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftTagFilterRecipe].
class RaftTagFilterRecipeStyle {
  const RaftTagFilterRecipeStyle({
    required this.root, required this.trigger, required this.more, required this.clear});
  final RaftSlotStyle root, trigger, more, clear;
  Map<String, RaftSlotStyle> get slots => {'root': root, 'trigger': trigger, 'more': more, 'clear': clear};
}

/// raft-ui recipe `tagFilter` (`dist/components/tag-filter/tag-filter.mjs`, index.mjs:31276).
///
/// Used by: ComboboxTagFilter, TagFilter, TagFilterClear, TagFilterMore, TagFilterTrigger.
abstract final class RaftTagFilterRecipe {
  static const String recipeName = 'tagFilter';
  static const List<String> slotNames = ['root', 'trigger', 'more', 'clear'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftTagFilterRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftTagFilterRecipeStyle(root: s[0], trigger: s[1], more: s[2], clear: s[3]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2665, 2023, 2310, 2146, 2741, 2045, 1337, 1336, 1342, 1335, 1341, 1447, 1448, 1446, 1449],
    [2011, 2012, 2005, 2013, 2009, 2010, 2008, 1999, 2000, 2002, 2004, 2003, 2001, 2007, 1998, 2006],
    [2741, 1058, 2719, 2596, 2566, 2546, 2536, 2548],
    [2023, 2741, 2045, 2050, 2460, 2704, 2845, 1936, 735, 1540, 1541, 2665, 2763, 2337, 2626, 380, 862, 891, 894, 925, 867, 880, 2546, 2536, 2548],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3],
  ];
}
