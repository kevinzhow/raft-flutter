// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftSearchEntityRecipeStyle extends RaftRecipeSlots {
  RaftSearchEntityRecipeStyle({required RaftSlotStyle entity, required RaftSlotStyle entityLeading, required RaftSlotStyle entityIcon, required RaftSlotStyle entityActivity, required RaftSlotStyle entityContent, required RaftSlotStyle entityHeader, required RaftSlotStyle entityTitle, required RaftSlotStyle entityDescription}) : super([entity, entityLeading, entityIcon, entityActivity, entityContent, entityHeader, entityTitle, entityDescription], RaftSearchEntityRecipe.slotNames);
  const RaftSearchEntityRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get entity => slotAt(0); RaftSlotStyle get entityLeading => slotAt(1); RaftSlotStyle get entityIcon => slotAt(2); RaftSlotStyle get entityActivity => slotAt(3); RaftSlotStyle get entityContent => slotAt(4); RaftSlotStyle get entityHeader => slotAt(5); RaftSlotStyle get entityTitle => slotAt(6); RaftSlotStyle get entityDescription => slotAt(7);
}
abstract final class RaftSearchEntityRecipe {
  static const String recipeName = 'searchEntity';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftSearchEntityRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftSearchEntityRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(126);
}
