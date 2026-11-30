// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftMaterialProgressRecipeStyle extends RaftRecipeSlots {
  RaftMaterialProgressRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle determinate, required RaftSlotStyle arc, required RaftSlotStyle arrow, required RaftSlotStyle indeterminate}) : super([root, determinate, arc, arrow, indeterminate], RaftMaterialProgressRecipe.slotNames);
  const RaftMaterialProgressRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get determinate => slotAt(1); RaftSlotStyle get arc => slotAt(2); RaftSlotStyle get arrow => slotAt(3); RaftSlotStyle get indeterminate => slotAt(4);
}
abstract final class RaftMaterialProgressRecipe {
  static const String recipeName = 'materialProgress';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftMaterialProgressRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftMaterialProgressRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(145);
}
