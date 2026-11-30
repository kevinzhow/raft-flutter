// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftConversationPanelRecipeStyle extends RaftRecipeSlots {
  RaftConversationPanelRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle content, required RaftSlotStyle tabs, required RaftSlotStyle footer}) : super([root, content, tabs, footer], RaftConversationPanelRecipe.slotNames);
  const RaftConversationPanelRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get content => slotAt(1); RaftSlotStyle get tabs => slotAt(2); RaftSlotStyle get footer => slotAt(3);
}
abstract final class RaftConversationPanelRecipe {
  static const String recipeName = 'conversationPanel';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftConversationPanelRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftConversationPanelRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(29);
}
