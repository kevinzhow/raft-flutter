// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftTasksPanelRecipeStyle extends RaftRecipeSlots {
  RaftTasksPanelRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle toolbar, required RaftSlotStyle toolbarGroup, required RaftSlotStyle toolbarNewTask, required RaftSlotStyle toolbarFilters, required RaftSlotStyle toolbarView, required RaftSlotStyle toolbarLabel, required RaftSlotStyle viewport, required RaftSlotStyle empty}) : super([root, toolbar, toolbarGroup, toolbarNewTask, toolbarFilters, toolbarView, toolbarLabel, viewport, empty], RaftTasksPanelRecipe.slotNames);
  const RaftTasksPanelRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get toolbar => slotAt(1); RaftSlotStyle get toolbarGroup => slotAt(2); RaftSlotStyle get toolbarNewTask => slotAt(3); RaftSlotStyle get toolbarFilters => slotAt(4); RaftSlotStyle get toolbarView => slotAt(5); RaftSlotStyle get toolbarLabel => slotAt(6); RaftSlotStyle get viewport => slotAt(7); RaftSlotStyle get empty => slotAt(8);
}
abstract final class RaftTasksPanelRecipe {
  static const String recipeName = 'tasksPanel';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftTasksPanelRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftTasksPanelRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(118);
}
