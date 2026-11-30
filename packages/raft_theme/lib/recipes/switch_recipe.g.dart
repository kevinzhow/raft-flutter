// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftSwitchRecipeStyle extends RaftRecipeSlots {
  RaftSwitchRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle thumb}) : super([root, thumb], RaftSwitchRecipe.slotNames);
  const RaftSwitchRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get thumb => slotAt(1);
}
abstract final class RaftSwitchRecipe {
  static const String recipeName = 'switchRecipe';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftSwitchRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftSwitchRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(49);
}
