// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `textareaCounter`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftTextareaCounterRecipeStyle extends RaftRecipeSlots {
  RaftTextareaCounterRecipeStyle({required RaftSlotStyle root})
    : super([root], RaftTextareaCounterRecipe.slotNames);
  const RaftTextareaCounterRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
}

abstract final class RaftTextareaCounterRecipe {
  static const String recipeName = 'textareaCounter';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('overLimit', ['true', 'false'], 'false', false),
  ];
  static RaftTextareaCounterRecipeStyle resolve({
    bool? overLimit,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftTextareaCounterRecipeStyle._(
    _r.eval([overLimit?.toString()], states, tokens),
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
    'JBoBBHJvb3QIqQsFPDLgByYGEAIHAQQHAgMABQaABwUGAgMBAAE=',
  );
}
