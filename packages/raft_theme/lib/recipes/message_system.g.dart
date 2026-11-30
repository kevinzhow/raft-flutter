// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftMessageSystemRecipeStyle extends RaftRecipeSlots {
  RaftMessageSystemRecipeStyle({required RaftSlotStyle systemRoot, required RaftSlotStyle systemTime, required RaftSlotStyle systemContent, required RaftSlotStyle systemGroup, required RaftSlotStyle systemGroupHeader, required RaftSlotStyle systemGroupDisclosure, required RaftSlotStyle systemGroupSummary, required RaftSlotStyle systemGroupChevron}) : super([systemRoot, systemTime, systemContent, systemGroup, systemGroupHeader, systemGroupDisclosure, systemGroupSummary, systemGroupChevron], RaftMessageSystemRecipe.slotNames);
  const RaftMessageSystemRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get systemRoot => slotAt(0); RaftSlotStyle get systemTime => slotAt(1); RaftSlotStyle get systemContent => slotAt(2); RaftSlotStyle get systemGroup => slotAt(3); RaftSlotStyle get systemGroupHeader => slotAt(4); RaftSlotStyle get systemGroupDisclosure => slotAt(5); RaftSlotStyle get systemGroupSummary => slotAt(6); RaftSlotStyle get systemGroupChevron => slotAt(7);
}
abstract final class RaftMessageSystemRecipe {
  static const String recipeName = 'messageSystem';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftMessageSystemRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftMessageSystemRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(69);
}
