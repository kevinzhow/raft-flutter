// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `webMenuAction`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftWebMenuActionRecipeStyle extends RaftRecipeSlots {
  RaftWebMenuActionRecipeStyle({required RaftSlotStyle root})
    : super([root], RaftWebMenuActionRecipe.slotNames);
  const RaftWebMenuActionRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
}

abstract final class RaftWebMenuActionRecipe {
  static const String recipeName = 'webMenuAction';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftWebMenuActionRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftWebMenuActionRecipeStyle._(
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
    'REMBBHJvb3QZwwIBGIYCBNkFCgoTARE1AwuNA/kBhgGbARwffgsPPjIBGQoPGA4NExESFgME'
    'DBQLFRAXCQgCAAEGBwUAAA==',
  );
}
