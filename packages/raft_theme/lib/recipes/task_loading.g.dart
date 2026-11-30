// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `taskLoading`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftTaskLoadingRecipeStyle extends RaftRecipeSlots {
  RaftTaskLoadingRecipeStyle({
    required RaftSlotStyle list,
    required RaftSlotStyle row,
  }) : super([list, row], RaftTaskLoadingRecipe.slotNames);
  const RaftTaskLoadingRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get list => slotAt(0);
  RaftSlotStyle get row => slotAt(1);
}

abstract final class RaftTaskLoadingRecipe {
  static const String recipeName = 'taskLoading';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftTaskLoadingRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftTaskLoadingRecipeStyle._(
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
    'Li0CBGxpc3QDcm93Co8HHA6/AwQ+igWUAcYBIwIDAwQFCgMGBAcFCAECAAkAAAAB',
  );
}
