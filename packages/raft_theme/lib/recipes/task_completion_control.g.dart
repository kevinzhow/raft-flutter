// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `taskCompletionControl`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftTaskCompletionControlRecipeStyle extends RaftRecipeSlots {
  RaftTaskCompletionControlRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle indicator,
  }) : super([root, indicator], RaftTaskCompletionControlRecipe.slotNames);
  const RaftTaskCompletionControlRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get indicator => slotAt(1);
}

abstract final class RaftTaskCompletionControlRecipe {
  static const String recipeName = 'taskCompletionControl';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('preview', ['true', 'false'], null, true),
  ];
  static RaftTaskCompletionControlRecipeStyle resolve({
    bool? preview,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftTaskCompletionControlRecipeStyle._(
    _r.eval([preview?.toString()], states, tokens),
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
    'XUACBHJvb3QJaW5kaWNhdG9yE74FFQaMArgBggKZAbkBRhEF+gJIG1chIRSDAQQQDggREBIJ'
    'CgsDDwQBAAIMBQENEc0AEgMHAg0GgAgEAAEBAwE=',
  );
}
