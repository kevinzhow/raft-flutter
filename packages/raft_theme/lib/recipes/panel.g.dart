// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftPanelRecipeEdge { inset('inset'), attached('attached'); const RaftPanelRecipeEdge(this.css); final String css; }
class RaftPanelRecipeStyle extends RaftRecipeSlots {
  RaftPanelRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle header, required RaftSlotStyle body, required RaftSlotStyle scrollViewport, required RaftSlotStyle nativeScrollViewport, required RaftSlotStyle scrollContent, required RaftSlotStyle section, required RaftSlotStyle footer}) : super([root, header, body, scrollViewport, nativeScrollViewport, scrollContent, section, footer], RaftPanelRecipe.slotNames);
  const RaftPanelRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get header => slotAt(1); RaftSlotStyle get body => slotAt(2); RaftSlotStyle get scrollViewport => slotAt(3); RaftSlotStyle get nativeScrollViewport => slotAt(4); RaftSlotStyle get scrollContent => slotAt(5); RaftSlotStyle get section => slotAt(6); RaftSlotStyle get footer => slotAt(7);
}
abstract final class RaftPanelRecipe {
  static const String recipeName = 'panel';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftPanelRecipeStyle resolve({RaftPanelRecipeEdge? edge, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftPanelRecipeStyle._(_r.eval([edge?.css], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(28);
}
