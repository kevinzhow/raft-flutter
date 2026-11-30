// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftContextMenuRecipeStyle extends RaftRecipeSlots {
  RaftContextMenuRecipeStyle({required RaftSlotStyle trigger, required RaftSlotStyle positioner, required RaftSlotStyle content, required RaftSlotStyle item, required RaftSlotStyle radioItem, required RaftSlotStyle submenuTrigger, required RaftSlotStyle itemLabel, required RaftSlotStyle footer, required RaftSlotStyle label, required RaftSlotStyle shortcut, required RaftSlotStyle separator, required RaftSlotStyle indicator}) : super([trigger, positioner, content, item, radioItem, submenuTrigger, itemLabel, footer, label, shortcut, separator, indicator], RaftContextMenuRecipe.slotNames);
  const RaftContextMenuRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get trigger => slotAt(0); RaftSlotStyle get positioner => slotAt(1); RaftSlotStyle get content => slotAt(2); RaftSlotStyle get item => slotAt(3); RaftSlotStyle get radioItem => slotAt(4); RaftSlotStyle get submenuTrigger => slotAt(5); RaftSlotStyle get itemLabel => slotAt(6); RaftSlotStyle get footer => slotAt(7); RaftSlotStyle get label => slotAt(8); RaftSlotStyle get shortcut => slotAt(9); RaftSlotStyle get separator => slotAt(10); RaftSlotStyle get indicator => slotAt(11);
}
abstract final class RaftContextMenuRecipe {
  static const String recipeName = 'contextMenu';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftContextMenuRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftContextMenuRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(32);
}
