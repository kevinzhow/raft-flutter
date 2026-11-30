// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `buttonSplitMain`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftButtonSplitMainRecipeStyle extends RaftRecipeSlots {
  RaftButtonSplitMainRecipeStyle({required RaftSlotStyle base})
    : super([base], RaftButtonSplitMainRecipe.slotNames);
  const RaftButtonSplitMainRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get base => slotAt(0);
}

abstract final class RaftButtonSplitMainRecipe {
  static const String recipeName = 'buttonSplitMain';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftButtonSplitMainRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftButtonSplitMainRecipeStyle._(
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
    'FhUBBGJhc2UEsgfwA+oHFQEEAwACAQAA',
  );
}
