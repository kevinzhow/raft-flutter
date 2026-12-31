// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `composer`.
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

/// raft-ui recipe `composer` (`dist/components/composer/composer.recipe.mjs`, index.mjs:18084).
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
    [1522, 2977, 1527, 1590, 2482, 2702, 1005, 2639, 2617, 2504, 1016, 973, 2850, 2744, 1928],
    [2977, 2314, 609],
    [2090, 2977, 2673, 997, 2464, 1508, 2298, 2634, 1579, 2838, 1578, 2850, 2533],
    [1522, 2049, 2053, 2359, 1600, 2246],
    [1522, 2049, 1600],
    [2772, 2701, 2855, 2271, 2269, 2219, 2214, 1469, 1467, 832, 830, 488],
    [2701],
    [2701, 2271, 2269, 2219, 2214],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 4, 5, 6], [0, 1, 2, 3, 4, 4, 5, 7], [0, 1, 2, 3, 4, 4, 5, 6],
  ];
}
