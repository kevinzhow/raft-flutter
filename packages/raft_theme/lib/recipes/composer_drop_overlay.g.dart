// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftComposerDropOverlayRecipeStyle extends RaftRecipeSlots {
  RaftComposerDropOverlayRecipeStyle({required RaftSlotStyle dropOverlay, required RaftSlotStyle dropOverlayLabel, required RaftSlotStyle dropOverlayIconCluster, required RaftSlotStyle dropOverlayIcon}) : super([dropOverlay, dropOverlayLabel, dropOverlayIconCluster, dropOverlayIcon], RaftComposerDropOverlayRecipe.slotNames);
  const RaftComposerDropOverlayRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get dropOverlay => slotAt(0); RaftSlotStyle get dropOverlayLabel => slotAt(1); RaftSlotStyle get dropOverlayIconCluster => slotAt(2); RaftSlotStyle get dropOverlayIcon => slotAt(3);
}
abstract final class RaftComposerDropOverlayRecipe {
  static const String recipeName = 'composerDropOverlay';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftComposerDropOverlayRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftComposerDropOverlayRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(92);
}
