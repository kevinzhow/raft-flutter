// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftSearchTriggerRecipeStyle extends RaftRecipeSlots {
  RaftSearchTriggerRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle label, required RaftSlotStyle shortcut}) : super([root, label, shortcut], RaftSearchTriggerRecipe.slotNames);
  const RaftSearchTriggerRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get label => slotAt(1); RaftSlotStyle get shortcut => slotAt(2);
}
abstract final class RaftSearchTriggerRecipe {
  static const String recipeName = 'searchTrigger';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftSearchTriggerRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftSearchTriggerRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(129);
}
