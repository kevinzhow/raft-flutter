// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `panelSplitActionToggle`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftPanelSplitActionToggleRecipeStyle extends RaftRecipeSlots {
  RaftPanelSplitActionToggleRecipeStyle({required RaftSlotStyle base})
    : super([base], RaftPanelSplitActionToggleRecipe.slotNames);
  const RaftPanelSplitActionToggleRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get base => slotAt(0);
}

abstract final class RaftPanelSplitActionToggleRecipe {
  static const String recipeName = 'panelSplitActionToggle';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftPanelSplitActionToggleRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftPanelSplitActionToggleRecipeStyle._(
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
    'fHsBBGJhc2U12AIECLsBmgEIEgc+Vj8W2AEFAQIBYgIBAwEBAUZKAwcHCXsqmwE+EQXKASuF'
    'AQZcOAsVFAwSEDkjB0wxATUrITQvIiMnHDAuJjMYAAEfJSwKCyopJAYFMhkCAw4QHTEbDA8N'
    'ExIWFBURKC0HGggXCR4gBAAA',
  );
}
