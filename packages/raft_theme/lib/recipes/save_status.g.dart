// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftSaveStatusRecipeStyle extends RaftRecipeSlots {
  RaftSaveStatusRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle error}) : super([root, error], RaftSaveStatusRecipe.slotNames);
  const RaftSaveStatusRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get error => slotAt(1);
}
abstract final class RaftSaveStatusRecipe {
  static const String recipeName = 'saveStatus';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftSaveStatusRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftSaveStatusRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(148);
}
