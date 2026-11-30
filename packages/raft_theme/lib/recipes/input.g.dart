// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftInputRecipeStyle extends RaftRecipeSlots {
  RaftInputRecipeStyle({required RaftSlotStyle root}) : super([root], RaftInputRecipe.slotNames);
  const RaftInputRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
}
abstract final class RaftInputRecipe {
  static const String recipeName = 'input';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftInputRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftInputRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(42);
}
