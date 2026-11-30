// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftWebDialogCardRecipePresentation { centered('centered'), sheet('sheet'); const RaftWebDialogCardRecipePresentation(this.css); final String css; }
class RaftWebDialogCardRecipeStyle extends RaftRecipeSlots {
  RaftWebDialogCardRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle header, required RaftSlotStyle scrollArea, required RaftSlotStyle body, required RaftSlotStyle description, required RaftSlotStyle title, required RaftSlotStyle close, required RaftSlotStyle defaultWidth, required RaftSlotStyle glyph}) : super([root, header, scrollArea, body, description, title, close, defaultWidth, glyph], RaftWebDialogCardRecipe.slotNames);
  const RaftWebDialogCardRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get header => slotAt(1); RaftSlotStyle get scrollArea => slotAt(2); RaftSlotStyle get body => slotAt(3); RaftSlotStyle get description => slotAt(4); RaftSlotStyle get title => slotAt(5); RaftSlotStyle get close => slotAt(6); RaftSlotStyle get defaultWidth => slotAt(7); RaftSlotStyle get glyph => slotAt(8);
}
abstract final class RaftWebDialogCardRecipe {
  static const String recipeName = 'webDialogCard';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftWebDialogCardRecipeStyle resolve({RaftWebDialogCardRecipePresentation? presentation, bool? description, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftWebDialogCardRecipeStyle._(_r.eval([presentation?.css, description?.toString()], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(157);
}
