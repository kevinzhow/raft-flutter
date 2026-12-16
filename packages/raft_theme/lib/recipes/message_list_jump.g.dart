// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageListJump`.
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

/// raft-ui recipe `messageListJump` (`dist/components/message-list/message-list.recipe.mjs`, index.mjs:16948).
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
    [729, 2037, 2990, 2356, 1518, 2969, 2163, 2045, 2050, 1600, 1610, 1031, 1528],
    [2023, 2741, 2048, 122],
    [2702, 1017, 2848, 1949, 485, 762, 793, 785, 2218, 2221, 2220],
    [729, 2037, 2990, 2356, 1518, 2969, 2163, 1527, 2045, 2050, 1600, 1610, 2889],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2], [3, 1, 2],
  ];
}
