// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftMessageCardRecipeStyle extends RaftRecipeSlots {
  RaftMessageCardRecipeStyle({required RaftSlotStyle source, required RaftSlotStyle sourceIcon, required RaftSlotStyle sourceName, required RaftSlotStyle sourceHost, required RaftSlotStyle sourceHostText, required RaftSlotStyle sourceFooter, required RaftSlotStyle body, required RaftSlotStyle eyebrow, required RaftSlotStyle title, required RaftSlotStyle heading, required RaftSlotStyle meta, required RaftSlotStyle actions, required RaftSlotStyle actionRow, required RaftSlotStyle actionGroup, required RaftSlotStyle inset, required RaftSlotStyle popover}) : super([source, sourceIcon, sourceName, sourceHost, sourceHostText, sourceFooter, body, eyebrow, title, heading, meta, actions, actionRow, actionGroup, inset, popover], RaftMessageCardRecipe.slotNames);
  const RaftMessageCardRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get source => slotAt(0); RaftSlotStyle get sourceIcon => slotAt(1); RaftSlotStyle get sourceName => slotAt(2); RaftSlotStyle get sourceHost => slotAt(3); RaftSlotStyle get sourceHostText => slotAt(4); RaftSlotStyle get sourceFooter => slotAt(5); RaftSlotStyle get body => slotAt(6); RaftSlotStyle get eyebrow => slotAt(7); RaftSlotStyle get title => slotAt(8); RaftSlotStyle get heading => slotAt(9); RaftSlotStyle get meta => slotAt(10); RaftSlotStyle get actions => slotAt(11); RaftSlotStyle get actionRow => slotAt(12); RaftSlotStyle get actionGroup => slotAt(13); RaftSlotStyle get inset => slotAt(14); RaftSlotStyle get popover => slotAt(15);
}
abstract final class RaftMessageCardRecipe {
  static const String recipeName = 'messageCard';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftMessageCardRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftMessageCardRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(38);
}
