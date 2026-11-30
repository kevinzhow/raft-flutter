// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftFormSectionRecipeStyle extends RaftRecipeSlots {
  RaftFormSectionRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle head, required RaftSlotStyle titleRow, required RaftSlotStyle title, required RaftSlotStyle description}) : super([root, head, titleRow, title, description], RaftFormSectionRecipe.slotNames);
  const RaftFormSectionRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get head => slotAt(1); RaftSlotStyle get titleRow => slotAt(2); RaftSlotStyle get title => slotAt(3); RaftSlotStyle get description => slotAt(4);
}
abstract final class RaftFormSectionRecipe {
  static const String recipeName = 'formSection';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftFormSectionRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftFormSectionRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(15);
}
