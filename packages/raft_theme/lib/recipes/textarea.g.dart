// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `textarea`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftTextareaRecipeStyle extends RaftRecipeSlots {
  RaftTextareaRecipeStyle({required RaftSlotStyle root})
    : super([root], RaftTextareaRecipe.slotNames);
  const RaftTextareaRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
}

abstract final class RaftTextareaRecipe {
  static const String recipeName = 'textarea';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftTextareaRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftTextareaRecipeStyle._(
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
    'S0oBBHJvb3QejwcaBAusAl8DAwYCAgoDPwwBkAWLATULKUIRExgTYwJPMAEeAR0QFhIUGA8a'
    'DhEVFwIDABsTGRwLDA0EBwkGBQoIAAA=',
  );
}
