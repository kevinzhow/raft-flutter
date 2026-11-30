// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftProfilePanelRecipeStyle extends RaftRecipeSlots {
  RaftProfilePanelRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle header, required RaftSlotStyle headerContent, required RaftSlotStyle section}) : super([root, header, headerContent, section], RaftProfilePanelRecipe.slotNames);
  const RaftProfilePanelRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get header => slotAt(1); RaftSlotStyle get headerContent => slotAt(2); RaftSlotStyle get section => slotAt(3);
}
abstract final class RaftProfilePanelRecipe {
  static const String recipeName = 'profilePanel';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftProfilePanelRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftProfilePanelRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(109);
}
