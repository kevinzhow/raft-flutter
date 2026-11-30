// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftListRowRecipeVariant { default_('default'), plain('plain'), entry('entry'); const RaftListRowRecipeVariant(this.css); final String css; }
class RaftListRowRecipeStyle extends RaftRecipeSlots {
  RaftListRowRecipeStyle({required RaftSlotStyle group, required RaftSlotStyle root, required RaftSlotStyle icon, required RaftSlotStyle body, required RaftSlotStyle line, required RaftSlotStyle title, required RaftSlotStyle subtitle, required RaftSlotStyle description, required RaftSlotStyle meta, required RaftSlotStyle value, required RaftSlotStyle chevron}) : super([group, root, icon, body, line, title, subtitle, description, meta, value, chevron], RaftListRowRecipe.slotNames);
  const RaftListRowRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get group => slotAt(0); RaftSlotStyle get root => slotAt(1); RaftSlotStyle get icon => slotAt(2); RaftSlotStyle get body => slotAt(3); RaftSlotStyle get line => slotAt(4); RaftSlotStyle get title => slotAt(5); RaftSlotStyle get subtitle => slotAt(6); RaftSlotStyle get description => slotAt(7); RaftSlotStyle get meta => slotAt(8); RaftSlotStyle get value => slotAt(9); RaftSlotStyle get chevron => slotAt(10);
}
abstract final class RaftListRowRecipe {
  static const String recipeName = 'listRow';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftListRowRecipeStyle resolve({RaftListRowRecipeVariant? variant, bool? interactive, bool? attached, bool? cell, bool? wrap, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftListRowRecipeStyle._(_r.eval([variant?.css, interactive?.toString(), attached?.toString(), cell?.toString(), wrap?.toString()], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(18);
}
