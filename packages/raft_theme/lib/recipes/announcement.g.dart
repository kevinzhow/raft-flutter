// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftAnnouncementRecipeStyle extends RaftRecipeSlots {
  RaftAnnouncementRecipeStyle({required RaftSlotStyle content, required RaftSlotStyle body, required RaftSlotStyle header, required RaftSlotStyle label, required RaftSlotStyle dot, required RaftSlotStyle title, required RaftSlotStyle picture, required RaftSlotStyle text, required RaftSlotStyle footer, required RaftSlotStyle action, required RaftSlotStyle secondary}) : super([content, body, header, label, dot, title, picture, text, footer, action, secondary], RaftAnnouncementRecipe.slotNames);
  const RaftAnnouncementRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get content => slotAt(0); RaftSlotStyle get body => slotAt(1); RaftSlotStyle get header => slotAt(2); RaftSlotStyle get label => slotAt(3); RaftSlotStyle get dot => slotAt(4); RaftSlotStyle get title => slotAt(5); RaftSlotStyle get picture => slotAt(6); RaftSlotStyle get text => slotAt(7); RaftSlotStyle get footer => slotAt(8); RaftSlotStyle get action => slotAt(9); RaftSlotStyle get secondary => slotAt(10);
}
abstract final class RaftAnnouncementRecipe {
  static const String recipeName = 'announcement';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftAnnouncementRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftAnnouncementRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(138);
}
