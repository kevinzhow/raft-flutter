// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `textSelectionToolbar`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftTextSelectionToolbarRecipeStyle extends RaftRecipeSlots {
  RaftTextSelectionToolbarRecipeStyle({
    required RaftSlotStyle toolbar,
    required RaftSlotStyle button,
    required RaftSlotStyle separator,
  }) : super([
         toolbar,
         button,
         separator,
       ], RaftTextSelectionToolbarRecipe.slotNames);
  const RaftTextSelectionToolbarRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get toolbar => slotAt(0);
  RaftSlotStyle get button => slotAt(1);
  RaftSlotStyle get separator => slotAt(2);
}

abstract final class RaftTextSelectionToolbarRecipe {
  static const String recipeName = 'textSelectionToolbar';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftTextSelectionToolbarRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftTextSelectionToolbarRecipeStyle._(
    _r.eval(const [], states, tokens),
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
    'dnIDB3Rvb2xiYXIGYnV0dG9uCXNlcGFyYXRvciPaAwQOzQHaAQPiAycKDwG/AQN+T7IBIyeD'
    'AQYIjQErAgIMARUNA1wHTTQCAw8GEQ4bCRMaFB4IBBYYFxwTBh0OChIgDBkPEBUiHw0DBwEA'
    'AgQhHQsFAAAAgAo=',
  );
}
