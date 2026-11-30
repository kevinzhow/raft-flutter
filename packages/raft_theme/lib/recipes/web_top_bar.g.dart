// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftWebTopBarRecipeStyle extends RaftRecipeSlots {
  RaftWebTopBarRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle start, required RaftSlotStyle center, required RaftSlotStyle end}) : super([root, start, center, end], RaftWebTopBarRecipe.slotNames);
  const RaftWebTopBarRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get start => slotAt(1); RaftSlotStyle get center => slotAt(2); RaftSlotStyle get end => slotAt(3);
}
abstract final class RaftWebTopBarRecipe {
  static const String recipeName = 'webTopBar';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftWebTopBarRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftWebTopBarRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(151);
}
