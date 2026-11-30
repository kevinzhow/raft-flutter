// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftRadioGroupRecipeStyle extends RaftRecipeSlots {
  RaftRadioGroupRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle item, required RaftSlotStyle indicator, required RaftSlotStyle dot}) : super([root, item, indicator, dot], RaftRadioGroupRecipe.slotNames);
  const RaftRadioGroupRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get item => slotAt(1); RaftSlotStyle get indicator => slotAt(2); RaftSlotStyle get dot => slotAt(3);
}
abstract final class RaftRadioGroupRecipe {
  static const String recipeName = 'radioGroup';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftRadioGroupRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftRadioGroupRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(48);
}
