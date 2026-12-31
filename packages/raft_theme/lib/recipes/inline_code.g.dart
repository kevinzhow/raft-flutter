// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `inlineCode`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `appearance` axis of `inlineCode` (default `default`); `css` is the value as written in the raft-ui source.
enum RaftInlineCodeRecipeAppearance {
  default_('default'), message('message');
  const RaftInlineCodeRecipeAppearance(this.css); final String css;
}

/// Resolved slots of [RaftInlineCodeRecipe].
class RaftInlineCodeRecipeStyle {
  const RaftInlineCodeRecipeStyle({required this.root});
  final RaftSlotStyle root;
  Map<String, RaftSlotStyle> get slots => {'root': root};
}

/// raft-ui recipe `inlineCode` (`dist/components/inline-code/inline-code.mjs`, index.mjs:13489).
///
/// Used by: InlineCode.
abstract final class RaftInlineCodeRecipe {
  static const String recipeName = 'inlineCode';
  static const List<String> slotNames = ['root'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('appearance', ['default', 'message'], 'default', false)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftInlineCodeRecipeStyle resolve({
    RaftInlineCodeRecipeAppearance? appearance, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([appearance?.css], states, tokens);
    return RaftInlineCodeRecipeStyle(root: s[0]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2711, 2635, 2669, 1577, 2821, 1578, 2850, 2986, 956],
    [2669, 1577, 2821, 2025, 1004, 2635, 807, 720, 2067, 1578, 2986, 2711, 956, 2621, 2500, 2850],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0], [1],
  ];
}
