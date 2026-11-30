// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftPanelHeaderRecipeSize { sm('sm'), md('md'); const RaftPanelHeaderRecipeSize(this.css); final String css; }
class RaftPanelHeaderRecipeStyle extends RaftRecipeSlots {
  RaftPanelHeaderRecipeStyle({required RaftSlotStyle header, required RaftSlotStyle sectionHeader, required RaftSlotStyle headerIcon, required RaftSlotStyle headerContent, required RaftSlotStyle heading, required RaftSlotStyle title, required RaftSlotStyle meta, required RaftSlotStyle status, required RaftSlotStyle activity, required RaftSlotStyle actions}) : super([header, sectionHeader, headerIcon, headerContent, heading, title, meta, status, activity, actions], RaftPanelHeaderRecipe.slotNames);
  const RaftPanelHeaderRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get header => slotAt(0); RaftSlotStyle get sectionHeader => slotAt(1); RaftSlotStyle get headerIcon => slotAt(2); RaftSlotStyle get headerContent => slotAt(3); RaftSlotStyle get heading => slotAt(4); RaftSlotStyle get title => slotAt(5); RaftSlotStyle get meta => slotAt(6); RaftSlotStyle get status => slotAt(7); RaftSlotStyle get activity => slotAt(8); RaftSlotStyle get actions => slotAt(9);
}
abstract final class RaftPanelHeaderRecipe {
  static const String recipeName = 'panelHeader';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftPanelHeaderRecipeStyle resolve({RaftPanelHeaderRecipeSize? size, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftPanelHeaderRecipeStyle._(_r.eval([size?.css], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(11);
}
