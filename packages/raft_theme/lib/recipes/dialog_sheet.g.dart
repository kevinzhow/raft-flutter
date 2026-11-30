// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftDialogSheetRecipeStyle extends RaftRecipeSlots {
  RaftDialogSheetRecipeStyle({required RaftSlotStyle content, required RaftSlotStyle overlay, required RaftSlotStyle header, required RaftSlotStyle title, required RaftSlotStyle commitSlot, required RaftSlotStyle body, required RaftSlotStyle barBody, required RaftSlotStyle bodyEnd}) : super([content, overlay, header, title, commitSlot, body, barBody, bodyEnd], RaftDialogSheetRecipe.slotNames);
  const RaftDialogSheetRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get content => slotAt(0); RaftSlotStyle get overlay => slotAt(1); RaftSlotStyle get header => slotAt(2); RaftSlotStyle get title => slotAt(3); RaftSlotStyle get commitSlot => slotAt(4); RaftSlotStyle get body => slotAt(5); RaftSlotStyle get barBody => slotAt(6); RaftSlotStyle get bodyEnd => slotAt(7);
}
abstract final class RaftDialogSheetRecipe {
  static const String recipeName = 'dialogSheet';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftDialogSheetRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftDialogSheetRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(2);
}
