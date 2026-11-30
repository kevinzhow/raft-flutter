// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftThreadPanelRecipeStyle extends RaftRecipeSlots {
  RaftThreadPanelRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle header, required RaftSlotStyle content, required RaftSlotStyle title, required RaftSlotStyle titleMeta, required RaftSlotStyle actions, required RaftSlotStyle search, required RaftSlotStyle searchTrailing, required RaftSlotStyle searchCount, required RaftSlotStyle originalMessage, required RaftSlotStyle replySummary, required RaftSlotStyle replyCount, required RaftSlotStyle footer}) : super([root, header, content, title, titleMeta, actions, search, searchTrailing, searchCount, originalMessage, replySummary, replyCount, footer], RaftThreadPanelRecipe.slotNames);
  const RaftThreadPanelRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get header => slotAt(1); RaftSlotStyle get content => slotAt(2); RaftSlotStyle get title => slotAt(3); RaftSlotStyle get titleMeta => slotAt(4); RaftSlotStyle get actions => slotAt(5); RaftSlotStyle get search => slotAt(6); RaftSlotStyle get searchTrailing => slotAt(7); RaftSlotStyle get searchCount => slotAt(8); RaftSlotStyle get originalMessage => slotAt(9); RaftSlotStyle get replySummary => slotAt(10); RaftSlotStyle get replyCount => slotAt(11); RaftSlotStyle get footer => slotAt(12);
}
abstract final class RaftThreadPanelRecipe {
  static const String recipeName = 'threadPanel';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftThreadPanelRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftThreadPanelRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(110);
}
