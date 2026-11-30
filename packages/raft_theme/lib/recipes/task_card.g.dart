// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftTaskCardRecipeStyle extends RaftRecipeSlots {
  RaftTaskCardRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle row, required RaftSlotStyle body, required RaftSlotStyle meta, required RaftSlotStyle channel, required RaftSlotStyle number, required RaftSlotStyle legacy, required RaftSlotStyle title, required RaftSlotStyle description}) : super([root, row, body, meta, channel, number, legacy, title, description], RaftTaskCardRecipe.slotNames);
  const RaftTaskCardRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get row => slotAt(1); RaftSlotStyle get body => slotAt(2); RaftSlotStyle get meta => slotAt(3); RaftSlotStyle get channel => slotAt(4); RaftSlotStyle get number => slotAt(5); RaftSlotStyle get legacy => slotAt(6); RaftSlotStyle get title => slotAt(7); RaftSlotStyle get description => slotAt(8);
}
abstract final class RaftTaskCardRecipe {
  static const String recipeName = 'taskCard';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftTaskCardRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftTaskCardRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(115);
}
