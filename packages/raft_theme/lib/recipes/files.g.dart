// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftFilesRecipeStyle extends RaftRecipeSlots {
  RaftFilesRecipeStyle({required RaftSlotStyle panel, required RaftSlotStyle viewport, required RaftSlotStyle list, required RaftSlotStyle row, required RaftSlotStyle rowOpen, required RaftSlotStyle thumbnail, required RaftSlotStyle image, required RaftSlotStyle content, required RaftSlotStyle name_, required RaftSlotStyle meta, required RaftSlotStyle metaItem, required RaftSlotStyle actions}) : super([panel, viewport, list, row, rowOpen, thumbnail, image, content, name_, meta, metaItem, actions], RaftFilesRecipe.slotNames);
  const RaftFilesRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get panel => slotAt(0); RaftSlotStyle get viewport => slotAt(1); RaftSlotStyle get list => slotAt(2); RaftSlotStyle get row => slotAt(3); RaftSlotStyle get rowOpen => slotAt(4); RaftSlotStyle get thumbnail => slotAt(5); RaftSlotStyle get image => slotAt(6); RaftSlotStyle get content => slotAt(7); RaftSlotStyle get name_ => slotAt(8); RaftSlotStyle get meta => slotAt(9); RaftSlotStyle get metaItem => slotAt(10); RaftSlotStyle get actions => slotAt(11);
}
abstract final class RaftFilesRecipe {
  static const String recipeName = 'files';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftFilesRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftFilesRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(93);
}
