// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftPopoverRecipeSize { default_('default'), item('item'); const RaftPopoverRecipeSize(this.css); final String css; }
class RaftPopoverRecipeStyle extends RaftRecipeSlots {
  RaftPopoverRecipeStyle({required RaftSlotStyle trigger, required RaftSlotStyle positioner, required RaftSlotStyle content, required RaftSlotStyle header, required RaftSlotStyle body, required RaftSlotStyle actions, required RaftSlotStyle separator, required RaftSlotStyle title, required RaftSlotStyle description, required RaftSlotStyle close, required RaftSlotStyle arrow, required RaftSlotStyle backdrop, required RaftSlotStyle viewport}) : super([trigger, positioner, content, header, body, actions, separator, title, description, close, arrow, backdrop, viewport], RaftPopoverRecipe.slotNames);
  const RaftPopoverRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get trigger => slotAt(0); RaftSlotStyle get positioner => slotAt(1); RaftSlotStyle get content => slotAt(2); RaftSlotStyle get header => slotAt(3); RaftSlotStyle get body => slotAt(4); RaftSlotStyle get actions => slotAt(5); RaftSlotStyle get separator => slotAt(6); RaftSlotStyle get title => slotAt(7); RaftSlotStyle get description => slotAt(8); RaftSlotStyle get close => slotAt(9); RaftSlotStyle get arrow => slotAt(10); RaftSlotStyle get backdrop => slotAt(11); RaftSlotStyle get viewport => slotAt(12);
}
abstract final class RaftPopoverRecipe {
  static const String recipeName = 'popover';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftPopoverRecipeStyle resolve({RaftPopoverRecipeSize? size, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftPopoverRecipeStyle._(_r.eval([size?.css], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(39);
}
