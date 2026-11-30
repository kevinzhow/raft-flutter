// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftKbdRecipeSize { sm('sm'), md('md'); const RaftKbdRecipeSize(this.css); final String css; }
class RaftKbdRecipeStyle extends RaftRecipeSlots {
  RaftKbdRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle group}) : super([root, group], RaftKbdRecipe.slotNames);
  const RaftKbdRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get group => slotAt(1);
}
abstract final class RaftKbdRecipe {
  static const String recipeName = 'kbd';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftKbdRecipeStyle resolve({RaftKbdRecipeSize? size, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftKbdRecipeStyle._(_r.eval([size?.css], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(31);
}
