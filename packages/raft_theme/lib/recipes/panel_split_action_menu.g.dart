// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftPanelSplitActionMenuRecipeStyle extends RaftRecipeSlots {
  RaftPanelSplitActionMenuRecipeStyle({required RaftSlotStyle base}) : super([base], RaftPanelSplitActionMenuRecipe.slotNames);
  const RaftPanelSplitActionMenuRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get base => slotAt(0);
}
abstract final class RaftPanelSplitActionMenuRecipe {
  static const String recipeName = 'panelSplitActionMenu';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftPanelSplitActionMenuRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftPanelSplitActionMenuRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(137);
}
