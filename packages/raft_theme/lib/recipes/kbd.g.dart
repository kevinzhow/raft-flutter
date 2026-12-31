// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `kbd`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `size` axis of `kbd` (default `sm`); `css` is the value as written in the raft-ui source.
enum RaftKbdRecipeSize {
  sm('sm'), md('md');
  const RaftKbdRecipeSize(this.css); final String css;
}

/// Resolved slots of [RaftKbdRecipe].
class RaftKbdRecipeStyle {
  const RaftKbdRecipeStyle({required this.root, required this.group});
  final RaftSlotStyle root, group;
  Map<String, RaftSlotStyle> get slots => {'root': root, 'group': group};
}

/// raft-ui recipe `kbd` (`dist/components/kbd/kbd.mjs`, index.mjs:6598).
///
/// Used by: Kbd, KbdGroup.
abstract final class RaftKbdRecipe {
  static const String recipeName = 'kbd';
  static const List<String> slotNames = ['root', 'group'];
  static const List<RaftRecipeAxis> axes = [RaftRecipeAxis('size', ['sm', 'md'], 'sm', false)];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftKbdRecipeStyle resolve({
    RaftKbdRecipeSize? size, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([size?.css], states, tokens);
    return RaftKbdRecipeStyle(root: s[0], group: s[1]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [..._classPrefix0, 485, 2317, 2698, 2635, 2868, 2852, 1969, 1968],
    [2027, 2049, 1588],
    [..._classPrefix0, 486, 1805, 2322, 2711, 2636, 2867, 2855, 956],
  ];
  static const List<int> _classPrefix0 = [2573, 2027, 2976, 2748, 2049, 2054, 1588, 2981, 2726, 499, 1577, 1578, 2033, 2037];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1], [2, 1],
  ];
}
