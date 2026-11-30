// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `kbdButton`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftKbdButtonRecipeStyle extends RaftRecipeSlots {
  RaftKbdButtonRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle placeholder,
    required RaftSlotStyle caret,
  }) : super([root, placeholder, caret], RaftKbdButtonRecipe.slotNames);
  const RaftKbdButtonRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get placeholder => slotAt(1);
  RaftSlotStyle get caret => slotAt(2);
}

abstract final class RaftKbdButtonRecipe {
  static const String recipeName = 'kbdButton';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftKbdButtonRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftKbdButtonRecipeStyle._(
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
    'gAEnAwRyb290C3BsYWNlaG9sZGVyBWNhcmV0KqoBqQQMGogBKDz8AQEBLYADmABOPEoRCcgB'
    'tgERxQIBATgOiQEjHBYQWA08MxIDISEZJBoXAwAiHwYjHicUAQIdGxwVDxAOExESCwwKDQcJ'
    'CAUgKRYlJgUFGCgkBAAAAAEAAg==',
  );
}
