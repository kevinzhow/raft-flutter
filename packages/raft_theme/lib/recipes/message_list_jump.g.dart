// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageListJump`.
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

/// raft-ui recipe `messageListJump` (`dist/components/message-list/message-list.recipe.mjs`, index.mjs:16953).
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
    [733, 2041, 2997, 2360, 1522, 2976, 2167, 2049, 2054, 1604, 1614, 1035, 1532],
    [2027, 2748, 2052, 123],
    [2709, 1021, 2855, 1953, 487, 766, 797, 789, 2222, 2225, 2224],
    [733, 2041, 2997, 2360, 1522, 2976, 2167, 1531, 2049, 2054, 1604, 1614, 2896],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2], [3, 1, 2],
  ];
}
