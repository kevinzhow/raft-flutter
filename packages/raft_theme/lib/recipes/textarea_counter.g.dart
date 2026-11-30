// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftTextareaCounterRecipeStyle extends RaftRecipeSlots {
  RaftTextareaCounterRecipeStyle({required RaftSlotStyle root}) : super([root], RaftTextareaCounterRecipe.slotNames);
  const RaftTextareaCounterRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
}
abstract final class RaftTextareaCounterRecipe {
  static const String recipeName = 'textareaCounter';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftTextareaCounterRecipeStyle resolve({bool? overLimit, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftTextareaCounterRecipeStyle._(_r.eval([overLimit?.toString()], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(58);
}
