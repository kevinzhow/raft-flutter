// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftChoiceListRecipeStyle extends RaftRecipeSlots {
  RaftChoiceListRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle searchInput, required RaftSlotStyle frame, required RaftSlotStyle scroller, required RaftSlotStyle rows, required RaftSlotStyle group, required RaftSlotStyle section, required RaftSlotStyle heading, required RaftSlotStyle item, required RaftSlotStyle media, required RaftSlotStyle body, required RaftSlotStyle label, required RaftSlotStyle description, required RaftSlotStyle meta, required RaftSlotStyle action, required RaftSlotStyle note, required RaftSlotStyle footer}) : super([root, searchInput, frame, scroller, rows, group, section, heading, item, media, body, label, description, meta, action, note, footer], RaftChoiceListRecipe.slotNames);
  const RaftChoiceListRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get searchInput => slotAt(1); RaftSlotStyle get frame => slotAt(2); RaftSlotStyle get scroller => slotAt(3); RaftSlotStyle get rows => slotAt(4); RaftSlotStyle get group => slotAt(5); RaftSlotStyle get section => slotAt(6); RaftSlotStyle get heading => slotAt(7); RaftSlotStyle get item => slotAt(8); RaftSlotStyle get media => slotAt(9); RaftSlotStyle get body => slotAt(10); RaftSlotStyle get label => slotAt(11); RaftSlotStyle get description => slotAt(12); RaftSlotStyle get meta => slotAt(13); RaftSlotStyle get action => slotAt(14); RaftSlotStyle get note => slotAt(15); RaftSlotStyle get footer => slotAt(16);
}
abstract final class RaftChoiceListRecipe {
  static const String recipeName = 'choiceList';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftChoiceListRecipeStyle resolve({bool? scroll, bool? fill, bool? hasAction, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftChoiceListRecipeStyle._(_r.eval([scroll?.toString(), fill?.toString(), hasAction?.toString()], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(147);
}
