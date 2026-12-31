// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `webHelpMenu`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftWebHelpMenuRecipe].
class RaftWebHelpMenuRecipeStyle {
  const RaftWebHelpMenuRecipeStyle({required this.root, required this.header});
  final RaftSlotStyle root, header;
  Map<String, RaftSlotStyle> get slots => {'root': root, 'header': header};
}

/// raft-ui recipe `webHelpMenu` (`Web src/components/layout/HelpMenu.tsx sha256:0d889640f5eea71bd9b11fa5effca2b7fcf8c7f7dedaf436c881ee941b620a5a`, index.mjs:1).
///
/// Used by: HelpMenu.
abstract final class RaftWebHelpMenuRecipe {
  static const String recipeName = 'webHelpMenu';
  static const List<String> slotNames = ['root', 'header'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftWebHelpMenuRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftWebHelpMenuRecipeStyle(root: s[0], header: s[1]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2103, 2141, 2469, 2464, 1522, 1527, 1586, 2702, 977, 2480, 2850, 2743, 2684, 2688, 2325],
    [2638, 2615, 2494, 1579, 2841, 1572, 2852],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1],
  ];
}
