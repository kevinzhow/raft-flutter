// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `panelActionBase`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftPanelActionBaseRecipeStyle extends RaftRecipeSlots {
  RaftPanelActionBaseRecipeStyle({required RaftSlotStyle base})
    : super([base], RaftPanelActionBaseRecipe.slotNames);
  const RaftPanelActionBaseRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get base => slotAt(0);
}

abstract final class RaftPanelActionBaseRecipe {
  static const String recipeName = 'panelActionBase';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftPanelActionBaseRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftPanelActionBaseRecipeStyle._(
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
    'V1YBBGJhc2Uh2AIECLsBmgEIEtIBCBaSA0oRrgGbAT4RBRezASuFAQaUAQsVFB4QOSpMMQEh'
    'GQ8gHBARFgwSHRsVHwoAAQ0UGggJBxgXEwYFHg4ECwIDAAA=',
  );
}
