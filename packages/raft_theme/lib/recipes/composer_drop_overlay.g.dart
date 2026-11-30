// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `composerDropOverlay`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftComposerDropOverlayRecipeStyle extends RaftRecipeSlots {
  RaftComposerDropOverlayRecipeStyle({
    required RaftSlotStyle dropOverlay,
    required RaftSlotStyle dropOverlayLabel,
    required RaftSlotStyle dropOverlayIconCluster,
    required RaftSlotStyle dropOverlayIcon,
  }) : super([
         dropOverlay,
         dropOverlayLabel,
         dropOverlayIconCluster,
         dropOverlayIcon,
       ], RaftComposerDropOverlayRecipe.slotNames);
  const RaftComposerDropOverlayRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get dropOverlay => slotAt(0);
  RaftSlotStyle get dropOverlayLabel => slotAt(1);
  RaftSlotStyle get dropOverlayIconCluster => slotAt(2);
  RaftSlotStyle get dropOverlayIcon => slotAt(3);
}

abstract final class RaftComposerDropOverlayRecipe {
  static const String recipeName = 'composerDropOverlay';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftComposerDropOverlayRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftComposerDropOverlayRecipeStyle._(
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
    'nQENBAtkcm9wT3ZlcmxheRDIAAsFTGFiZWwWyAAQC0ljb25DbHVzdGVyD8wAFkIe3gPVAb8B'
    'HR0BBAm+AwQ0AQuzAcoBDwWHAwOqAQwDDgEiWgMIZS0EDAEOHQgPEBYFBgcDAgsICQ8EERoM'
    'ChkLGwYTgBYJDRwHFxIDGBQVAIAABAEAAgAD',
  );
}
