// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `webHelpMenu`.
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
    [2099, 2137, 2465, 2460, 1518, 1523, 1582, 2695, 973, 2476, 2843, 2736, 2677, 2681, 2321],
    [2631, 2608, 2490, 1575, 2834, 1568, 2845],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1],
  ];
}
