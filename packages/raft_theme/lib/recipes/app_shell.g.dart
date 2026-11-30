// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftAppShellRecipeStyle extends RaftRecipeSlots {
  RaftAppShellRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle railSlot, required RaftSlotStyle sidebarSlot, required RaftSlotStyle mainSlot, required RaftSlotStyle panelSlot, required RaftSlotStyle overlaySlot}) : super([root, railSlot, sidebarSlot, mainSlot, panelSlot, overlaySlot], RaftAppShellRecipe.slotNames);
  const RaftAppShellRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get railSlot => slotAt(1); RaftSlotStyle get sidebarSlot => slotAt(2); RaftSlotStyle get mainSlot => slotAt(3); RaftSlotStyle get panelSlot => slotAt(4); RaftSlotStyle get overlaySlot => slotAt(5);
}
abstract final class RaftAppShellRecipe {
  static const String recipeName = 'appShell';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftAppShellRecipeStyle resolve({bool? overlay, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftAppShellRecipeStyle._(_r.eval([overlay?.toString()], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(106);
}
