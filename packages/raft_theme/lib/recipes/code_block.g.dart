// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftCodeBlockRecipeStyle extends RaftRecipeSlots {
  RaftCodeBlockRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle header, required RaftSlotStyle title, required RaftSlotStyle actions, required RaftSlotStyle corner, required RaftSlotStyle body, required RaftSlotStyle action}) : super([root, header, title, actions, corner, body, action], RaftCodeBlockRecipe.slotNames);
  const RaftCodeBlockRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get header => slotAt(1); RaftSlotStyle get title => slotAt(2); RaftSlotStyle get actions => slotAt(3); RaftSlotStyle get corner => slotAt(4); RaftSlotStyle get body => slotAt(5); RaftSlotStyle get action => slotAt(6);
}
abstract final class RaftCodeBlockRecipe {
  static const String recipeName = 'codeBlock';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftCodeBlockRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftCodeBlockRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(61);
}
