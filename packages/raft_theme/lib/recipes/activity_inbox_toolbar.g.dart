// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftActivityInboxToolbarRecipeStyle extends RaftRecipeSlots {
  RaftActivityInboxToolbarRecipeStyle({required RaftSlotStyle controls, required RaftSlotStyle selectionToolbar, required RaftSlotStyle selectionCount}) : super([controls, selectionToolbar, selectionCount], RaftActivityInboxToolbarRecipe.slotNames);
  const RaftActivityInboxToolbarRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get controls => slotAt(0); RaftSlotStyle get selectionToolbar => slotAt(1); RaftSlotStyle get selectionCount => slotAt(2);
}
abstract final class RaftActivityInboxToolbarRecipe {
  static const String recipeName = 'activityInboxToolbar';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftActivityInboxToolbarRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftActivityInboxToolbarRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(123);
}
