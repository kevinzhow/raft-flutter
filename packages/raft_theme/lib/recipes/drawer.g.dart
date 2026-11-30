// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftDrawerRecipeSide { down('down'), up('up'), left('left'), right('right'); const RaftDrawerRecipeSide(this.css); final String css; }
enum RaftDrawerRecipeAxis { x('x'), y('y'); const RaftDrawerRecipeAxis(this.css); final String css; }
class RaftDrawerRecipeStyle extends RaftRecipeSlots {
  RaftDrawerRecipeStyle({required RaftSlotStyle overlay, required RaftSlotStyle popup, required RaftSlotStyle content, required RaftSlotStyle swipeHandle, required RaftSlotStyle viewport, required RaftSlotStyle close, required RaftSlotStyle closeButton, required RaftSlotStyle closeIcon, required RaftSlotStyle header, required RaftSlotStyle body, required RaftSlotStyle footer, required RaftSlotStyle actions, required RaftSlotStyle title, required RaftSlotStyle description}) : super([overlay, popup, content, swipeHandle, viewport, close, closeButton, closeIcon, header, body, footer, actions, title, description], RaftDrawerRecipe.slotNames);
  const RaftDrawerRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get overlay => slotAt(0); RaftSlotStyle get popup => slotAt(1); RaftSlotStyle get content => slotAt(2); RaftSlotStyle get swipeHandle => slotAt(3); RaftSlotStyle get viewport => slotAt(4); RaftSlotStyle get close => slotAt(5); RaftSlotStyle get closeButton => slotAt(6); RaftSlotStyle get closeIcon => slotAt(7); RaftSlotStyle get header => slotAt(8); RaftSlotStyle get body => slotAt(9); RaftSlotStyle get footer => slotAt(10); RaftSlotStyle get actions => slotAt(11); RaftSlotStyle get title => slotAt(12); RaftSlotStyle get description => slotAt(13);
}
abstract final class RaftDrawerRecipe {
  static const String recipeName = 'drawer';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftDrawerRecipeStyle resolve({RaftDrawerRecipeSide? side, RaftDrawerRecipeAxis? axis, bool? snapPoints, bool? nested, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftDrawerRecipeStyle._(_r.eval([side?.css, axis?.css, snapPoints?.toString(), nested?.toString()], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(13);
}
