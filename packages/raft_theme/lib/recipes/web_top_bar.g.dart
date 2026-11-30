// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `webTopBar`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftWebTopBarRecipeStyle extends RaftRecipeSlots {
  RaftWebTopBarRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle start,
    required RaftSlotStyle center,
    required RaftSlotStyle end,
  }) : super([root, start, center, end], RaftWebTopBarRecipe.slotNames);
  const RaftWebTopBarRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get start => slotAt(1);
  RaftSlotStyle get center => slotAt(2);
  RaftSlotStyle get end => slotAt(3);
}

abstract final class RaftWebTopBarRecipe {
  static const String recipeName = 'webTopBar';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftWebTopBarRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftWebTopBarRecipeStyle._(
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
    'XEwEBHJvb3QFc3RhcnQGY2VudGVyA2VuZBWKAtoCrQIdDL4DOh8EsQHCAQUBA/gBrAEBTwJ8'
    'aQQKBwgKCRMDBAIUBgYFCg0PEgEEBQ4KC4ALAwwREACAAAQBAAIAAw==',
  );
}
