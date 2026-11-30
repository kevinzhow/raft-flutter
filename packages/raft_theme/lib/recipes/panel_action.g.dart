// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `panelAction`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftPanelActionRecipeStyle extends RaftRecipeSlots {
  RaftPanelActionRecipeStyle({required RaftSlotStyle base})
    : super([base], RaftPanelActionRecipe.slotNames);
  const RaftPanelActionRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get base => slotAt(0);
}

abstract final class RaftPanelActionRecipe {
  static const String recipeName = 'panelAction';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftPanelActionRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftPanelActionRecipeStyle._(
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
    'cxIBBGJhc2Uv2AIECLsBmgEIEj8BiABbjgEIFoIDBwQDAQFKCgcJpQGbAT4RBcoBK4UBBpQB'
    'CxUUHhA5IwdMMQYBLyUcLSgdHiIYKSchLBUAARogJg4PDSQjHwYFKxsEFgIDLhIUGSoXEBMR'
    'CQgMCgsHAAA=',
  );
}
