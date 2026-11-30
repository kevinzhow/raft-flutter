// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `profilePanel`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftProfilePanelRecipeStyle extends RaftRecipeSlots {
  RaftProfilePanelRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle header,
    required RaftSlotStyle headerContent,
    required RaftSlotStyle section,
  }) : super([
         root,
         header,
         headerContent,
         section,
       ], RaftProfilePanelRecipe.slotNames);
  const RaftProfilePanelRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get header => slotAt(1);
  RaftSlotStyle get headerContent => slotAt(2);
  RaftSlotStyle get section => slotAt(3);
}

abstract final class RaftProfilePanelRecipe {
  static const String recipeName = 'profilePanel';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftProfilePanelRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftProfilePanelRecipeStyle._(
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
    'WQ0EBHJvb3QGaGVhZGVyDZgGRENvbnRlbnQHc2VjdGlvbhC2BNgCK78DAQM0BtgBvQHnARKY'
    'AhkMpQEECwMICgsEBQAOAQYPAAIJBwMCDA0AAAABAAIAAw==',
  );
}
