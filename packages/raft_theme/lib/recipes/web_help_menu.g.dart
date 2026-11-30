// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftWebHelpMenuRecipeStyle extends RaftRecipeSlots {
  RaftWebHelpMenuRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle header}) : super([root, header], RaftWebHelpMenuRecipe.slotNames);
  const RaftWebHelpMenuRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get header => slotAt(1);
}
abstract final class RaftWebHelpMenuRecipe {
  static const String recipeName = 'webHelpMenu';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftWebHelpMenuRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftWebHelpMenuRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(155);
}
