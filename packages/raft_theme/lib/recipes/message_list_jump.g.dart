// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `messageListJump`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftMessageListJumpRecipeSide {
  bottom('bottom'),
  top('top');

  const RaftMessageListJumpRecipeSide(this.css);
  final String css;
}

class RaftMessageListJumpRecipeStyle extends RaftRecipeSlots {
  RaftMessageListJumpRecipeStyle({
    required RaftSlotStyle controls,
    required RaftSlotStyle group,
    required RaftSlotStyle dismiss,
  }) : super([controls, group, dismiss], RaftMessageListJumpRecipe.slotNames);
  const RaftMessageListJumpRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get controls => slotAt(0);
  RaftSlotStyle get group => slotAt(1);
  RaftSlotStyle get dismiss => slotAt(2);
}

abstract final class RaftMessageListJumpRecipe {
  static const String recipeName = 'messageListJump';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('side', ['bottom', 'top'], 'bottom', false),
  ];
  static RaftMessageListJumpRecipeStyle resolve({
    RaftMessageListJumpRecipeSide? side,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftMessageListJumpRecipeStyle._(
    _r.eval([side?.css], states, tokens),
    slotNames,
  );
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = RaftCompiledRecipe(
    raftRecipeEngine,
    recipeName,
    axes,
    'clwDCGNvbnRyb2xzBWdyb3VwB2Rpc21pc3MeedMC5wEdFQjQAQ6tAwgBRgm2AjELBgMCaDcC'
    'AX25Ah5oKFEUBA0CDx0XCBwTEBILDAcKBA4ZEQALGAYaDQEDBQQUFhWoHgAJiB8HGwEAAwAB'
    'AAI=',
  );
}
