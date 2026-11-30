// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftToggleGroupRecipeStyle extends RaftRecipeSlots {
  RaftToggleGroupRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle item, required RaftSlotStyle label}) : super([root, item, label], RaftToggleGroupRecipe.slotNames);
  const RaftToggleGroupRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get item => slotAt(1); RaftSlotStyle get label => slotAt(2);
}
abstract final class RaftToggleGroupRecipe {
  static const String recipeName = 'toggleGroup';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftToggleGroupRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftToggleGroupRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(55);
}
