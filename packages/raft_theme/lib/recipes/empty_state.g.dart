// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftEmptyStateRecipeStyle extends RaftRecipeSlots {
  RaftEmptyStateRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle content, required RaftSlotStyle icon, required RaftSlotStyle title, required RaftSlotStyle description, required RaftSlotStyle actions}) : super([root, content, icon, title, description, actions], RaftEmptyStateRecipe.slotNames);
  const RaftEmptyStateRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get content => slotAt(1); RaftSlotStyle get icon => slotAt(2); RaftSlotStyle get title => slotAt(3); RaftSlotStyle get description => slotAt(4); RaftSlotStyle get actions => slotAt(5);
}
abstract final class RaftEmptyStateRecipe {
  static const String recipeName = 'emptyState';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftEmptyStateRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftEmptyStateRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(100);
}
