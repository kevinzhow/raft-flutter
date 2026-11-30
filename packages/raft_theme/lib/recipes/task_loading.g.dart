// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftTaskLoadingRecipeStyle extends RaftRecipeSlots {
  RaftTaskLoadingRecipeStyle({required RaftSlotStyle list, required RaftSlotStyle row}) : super([list, row], RaftTaskLoadingRecipe.slotNames);
  const RaftTaskLoadingRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get list => slotAt(0); RaftSlotStyle get row => slotAt(1);
}
abstract final class RaftTaskLoadingRecipe {
  static const String recipeName = 'taskLoading';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftTaskLoadingRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftTaskLoadingRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(119);
}
