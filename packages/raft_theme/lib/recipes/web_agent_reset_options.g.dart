// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `webAgentResetOptions`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftWebAgentResetOptionsRecipe].
class RaftWebAgentResetOptionsRecipeStyle {
  const RaftWebAgentResetOptionsRecipeStyle({
    required this.root, required this.row, required this.indicator, required this.content,
    required this.title, required this.description});
  final RaftSlotStyle root, row, indicator, content, title, description;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'row': row, 'indicator': indicator, 'content': content, 'title': title,
    'description': description};
}

/// raft-ui recipe `webAgentResetOptions` (`Web src/components/agent/ResetAgentDialog.tsx sha256:a34342e9c508ca5329030957406d828936492a824620172dc78967f3f6d34a6b`, index.mjs:1).
///
/// Used by: ResetAgentDialogRadioOptions.
abstract final class RaftWebAgentResetOptionsRecipe {
  static const String recipeName = 'webAgentResetOptions';
  static const List<String> slotNames = ['root', 'row', 'indicator', 'content', 'title', 'description'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftWebAgentResetOptionsRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftWebAgentResetOptionsRecipeStyle(
      root: s[0], row: s[1], indicator: s[2], content: s[3], title: s[4], description: s[5]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1586],
    [1522, 2294, 2051, 1592, 2655],
    [2748],
    [1522, 2314, 1527, 1587],
    [2875, 1580, 2850],
    [2849, 1578, 2855],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5],
  ];
}
