// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `panelSplitActionMenu`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftPanelSplitActionMenuRecipeStyle extends RaftRecipeSlots {
  RaftPanelSplitActionMenuRecipeStyle({required RaftSlotStyle base})
    : super([base], RaftPanelSplitActionMenuRecipe.slotNames);
  const RaftPanelSplitActionMenuRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get base => slotAt(0);
}

abstract final class RaftPanelSplitActionMenuRecipe {
  static const String recipeName = 'panelSplitActionMenu';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftPanelSplitActionMenuRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftPanelSplitActionMenuRecipeStyle._(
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
    'iQEVAQRiYXNlPNgCBAS/AWoBLwgSDRMfAYgAblg+FroCSAcEAwEBSgMHBwl7KpsBPhEFmwEZ'
    'Fg4JFoMBBlw0DxUUEA4QOSMHTCAXATwxIzUkJS0eNjQsORoAASEyEhMwKAgHOBsDOxcZHzcd'
    'FRgWDQwQDg8LLiszLzoqKScKCSYcBQQRICIGFAIAAA==',
  );
}
