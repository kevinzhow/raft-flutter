// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftTaskCompletionControlRecipeStyle extends RaftRecipeSlots {
  RaftTaskCompletionControlRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle indicator}) : super([root, indicator], RaftTaskCompletionControlRecipe.slotNames);
  const RaftTaskCompletionControlRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get indicator => slotAt(1);
}
abstract final class RaftTaskCompletionControlRecipe {
  static const String recipeName = 'taskCompletionControl';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftTaskCompletionControlRecipeStyle resolve({bool? preview, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftTaskCompletionControlRecipeStyle._(_r.eval([preview?.toString()], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(149);
}
