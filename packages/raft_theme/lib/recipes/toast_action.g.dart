// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftToastActionRecipeStyle extends RaftRecipeSlots {
  RaftToastActionRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle content, required RaftSlotStyle loadingIndicator}) : super([root, content, loadingIndicator], RaftToastActionRecipe.slotNames);
  const RaftToastActionRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get content => slotAt(1); RaftSlotStyle get loadingIndicator => slotAt(2);
}
abstract final class RaftToastActionRecipe {
  static const String recipeName = 'toastAction';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftToastActionRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftToastActionRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(103);
}
