// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `composer`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftComposerRecipe].
class RaftComposerRecipeStyle {
  const RaftComposerRecipeStyle({
    required this.root, required this.inputFrame, required this.input, required this.toolbar,
    required this.actions, required this.meta, required this.iconButton, required this.submit});
  final RaftSlotStyle root, inputFrame, input, toolbar, actions, meta, iconButton, submit;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'inputFrame': inputFrame, 'input': input, 'toolbar': toolbar, 'actions': actions,
    'meta': meta, 'iconButton': iconButton, 'submit': submit};
}

/// raft-ui recipe `composer` (`dist/components/composer/composer.recipe.mjs`, index.mjs:17682).
///
/// Used by: Composer, ComposerActions, ComposerIconButton, ComposerInput, ComposerMeta, ComposerSubmit, ComposerToolbar.
abstract final class RaftComposerRecipe {
  static const String recipeName = 'composer';
  static const List<String> slotNames = [
    'root', 'inputFrame', 'input', 'toolbar', 'actions', 'meta', 'iconButton', 'submit'
  ];
  static const List<RaftRecipeAxis> axes = [RaftRecipeAxis('icon', ['true', 'false'], null, true)];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftComposerRecipeStyle resolve({
    bool? icon, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([icon?.toString()], states, tokens);
    return RaftComposerRecipeStyle(
      root: s[0], inputFrame: s[1], input: s[2], toolbar: s[3], actions: s[4], meta: s[5], iconButton: s[6],
      submit: s[7]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1442, 2797, 1446, 1508, 2338, 2539, 953, 2479, 2458, 2360, 964, 923, 2679, 2577, 1831],
    [2797, 2188, 578],
    [1967, 2797, 2512, 945, 2322, 1428, 2172, 2474, 1498, 2667, 1497, 2679, 2385],
    [1442, 1926, 1930, 2227, 1518, 2118],
    [1442, 1926, 1518],
    [2603, 2538, 2684, 2144, 2141, 2090, 2086, 1391, 1389, 790, 788, 460],
    [2538],
    [2538, 2144, 2141, 2090, 2086],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 4, 5, 6], [0, 1, 2, 3, 4, 4, 5, 7], [0, 1, 2, 3, 4, 4, 5, 6],
  ];
}
