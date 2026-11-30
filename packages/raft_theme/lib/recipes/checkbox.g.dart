// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftCheckboxRecipeStyle extends RaftRecipeSlots {
  RaftCheckboxRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle indicator}) : super([root, indicator], RaftCheckboxRecipe.slotNames);
  const RaftCheckboxRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get indicator => slotAt(1);
}
abstract final class RaftCheckboxRecipe {
  static const String recipeName = 'checkbox';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftCheckboxRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftCheckboxRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(23);
}
