// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `tagFilter`.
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

/// raft-ui recipe `tagFilter` (`dist/components/tag-filter/tag-filter.mjs`, index.mjs:31281).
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
    [2672, 2027, 2314, 2150, 2748, 2049, 1341, 1340, 1346, 1339, 1345, 1451, 1452, 1450, 1453],
    [2015, 2016, 2009, 2017, 2013, 2014, 2012, 2003, 2004, 2006, 2008, 2007, 2005, 2011, 2002, 2010],
    [2748, 1062, 2726, 2603, 2570, 2550, 2540, 2552],
    [2027, 2748, 2049, 2054, 2464, 2711, 2852, 1940, 739, 1544, 1545, 2672, 2770, 2341, 2633, 382, 866, 895, 898, 929, 871, 884, 2550, 2540, 2552],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3],
  ];
}
