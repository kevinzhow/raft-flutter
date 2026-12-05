// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `webHelpMenu`.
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
    [1980, 2016, 2327, 2322, 1442, 1446, 1504, 2539, 927, 2336, 2679, 2576, 2522, 2526, 2199],
    [2478, 2456, 2350, 1498, 2670, 1491, 2681],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1],
  ];
}
