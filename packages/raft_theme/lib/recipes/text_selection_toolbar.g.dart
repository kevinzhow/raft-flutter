// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftTextSelectionToolbarRecipeStyle extends RaftRecipeSlots {
  RaftTextSelectionToolbarRecipeStyle({required RaftSlotStyle toolbar, required RaftSlotStyle button, required RaftSlotStyle separator}) : super([toolbar, button, separator], RaftTextSelectionToolbarRecipe.slotNames);
  const RaftTextSelectionToolbarRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get toolbar => slotAt(0); RaftSlotStyle get button => slotAt(1); RaftSlotStyle get separator => slotAt(2);
}
abstract final class RaftTextSelectionToolbarRecipe {
  static const String recipeName = 'textSelectionToolbar';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftTextSelectionToolbarRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftTextSelectionToolbarRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(16);
}
