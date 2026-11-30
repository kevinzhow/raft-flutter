// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftMobileNavRecipeStyle extends RaftRecipeSlots {
  RaftMobileNavRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle item, required RaftSlotStyle itemLabel}) : super([root, item, itemLabel], RaftMobileNavRecipe.slotNames);
  const RaftMobileNavRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get item => slotAt(1); RaftSlotStyle get itemLabel => slotAt(2);
}
abstract final class RaftMobileNavRecipe {
  static const String recipeName = 'mobileNav';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftMobileNavRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftMobileNavRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(35);
}
