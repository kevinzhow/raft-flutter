// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `composer`.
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

/// raft-ui recipe `composer` (`dist/components/composer/composer.recipe.mjs`, index.mjs:18079).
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
    [1518, 2970, 1523, 1586, 2478, 2695, 1001, 2632, 2610, 2500, 1012, 969, 2843, 2737, 1924],
    [2970, 2310, 607],
    [2086, 2970, 2666, 993, 2460, 1504, 2294, 2627, 1575, 2831, 1574, 2843, 2529],
    [1518, 2045, 2049, 2355, 1596, 2242],
    [1518, 2045, 1596],
    [2765, 2694, 2848, 2267, 2265, 2215, 2210, 1465, 1463, 828, 826, 486],
    [2694],
    [2694, 2267, 2265, 2215, 2210],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 4, 5, 6], [0, 1, 2, 3, 4, 4, 5, 7], [0, 1, 2, 3, 4, 4, 5, 6],
  ];
}
