// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftSearchThreadRecipeStyle extends RaftRecipeSlots {
  RaftSearchThreadRecipeStyle({required RaftSlotStyle thread, required RaftSlotStyle threadHeader, required RaftSlotStyle threadMeta, required RaftSlotStyle threadTimestamp, required RaftSlotStyle threadTitle, required RaftSlotStyle threadMessages}) : super([thread, threadHeader, threadMeta, threadTimestamp, threadTitle, threadMessages], RaftSearchThreadRecipe.slotNames);
  const RaftSearchThreadRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get thread => slotAt(0); RaftSlotStyle get threadHeader => slotAt(1); RaftSlotStyle get threadMeta => slotAt(2); RaftSlotStyle get threadTimestamp => slotAt(3); RaftSlotStyle get threadTitle => slotAt(4); RaftSlotStyle get threadMessages => slotAt(5);
}
abstract final class RaftSearchThreadRecipe {
  static const String recipeName = 'searchThread';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftSearchThreadRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftSearchThreadRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(128);
}
