// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftTaskDndRecipeStyle extends RaftRecipeSlots {
  RaftTaskDndRecipeStyle({required RaftSlotStyle draggable, required RaftSlotStyle overlay, required RaftSlotStyle placeholder}) : super([draggable, overlay, placeholder], RaftTaskDndRecipe.slotNames);
  const RaftTaskDndRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get draggable => slotAt(0); RaftSlotStyle get overlay => slotAt(1); RaftSlotStyle get placeholder => slotAt(2);
}
abstract final class RaftTaskDndRecipe {
  static const String recipeName = 'taskDnd';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftTaskDndRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftTaskDndRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(116);
}
