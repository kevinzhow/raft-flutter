// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftPanelSplitActionMainRecipeStyle extends RaftRecipeSlots {
  RaftPanelSplitActionMainRecipeStyle({required RaftSlotStyle base}) : super([base], RaftPanelSplitActionMainRecipe.slotNames);
  const RaftPanelSplitActionMainRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get base => slotAt(0);
}
abstract final class RaftPanelSplitActionMainRecipe {
  static const String recipeName = 'panelSplitActionMain';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftPanelSplitActionMainRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftPanelSplitActionMainRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(135);
}
