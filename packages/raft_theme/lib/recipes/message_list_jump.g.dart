// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageListJump`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `side` axis of `messageListJump` (default `bottom`); `css` is the value as written in the raft-ui source.
enum RaftMessageListJumpRecipeSide {
  bottom('bottom'), top('top');
  const RaftMessageListJumpRecipeSide(this.css); final String css;
}

/// Resolved slots of [RaftMessageListJumpRecipe].
class RaftMessageListJumpRecipeStyle {
  const RaftMessageListJumpRecipeStyle({required this.controls, required this.group, required this.dismiss});
  final RaftSlotStyle controls, group, dismiss;
  Map<String, RaftSlotStyle> get slots => {'controls': controls, 'group': group, 'dismiss': dismiss};
}

/// raft-ui recipe `messageListJump` (`dist/components/message-list/message-list.recipe.mjs`, index.mjs:16551).
///
/// Used by: MessageListJumpControls, MessageListJumpPillDismiss, MessageListJumpPillGroup.
abstract final class RaftMessageListJumpRecipe {
  static const String recipeName = 'messageListJump';
  static const List<String> slotNames = ['controls', 'group', 'dismiss'];
  static const List<RaftRecipeAxis> axes = [RaftRecipeAxis('side', ['bottom', 'top'], 'bottom', false)];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftMessageListJumpRecipeStyle resolve({
    RaftMessageListJumpRecipeSide? side, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([side?.css], states, tokens);
    return RaftMessageListJumpRecipeStyle(controls: s[0], group: s[1], dismiss: s[2]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [697, 1919, 2816, 2228, 1442, 2796, 2039, 1926, 1931, 1522, 1531, 983, 1451],
    [1908, 2579, 1929, 116],
    [2546, 969, 2684, 1854, 459, 726, 756, 748, 2093, 2096, 2095],
    [697, 1919, 2816, 2228, 1442, 2796, 2039, 1450, 1926, 1931, 1522, 1531, 2725],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2], [3, 1, 2],
  ];
}
