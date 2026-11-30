// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftMessageAttachmentRecipeStyle extends RaftRecipeSlots {
  RaftMessageAttachmentRecipeStyle({required RaftSlotStyle group, required RaftSlotStyle card, required RaftSlotStyle title, required RaftSlotStyle meta, required RaftSlotStyle metaStart, required RaftSlotStyle metaEnd, required RaftSlotStyle summary, required RaftSlotStyle commentSummary, required RaftSlotStyle diffSummary, required RaftSlotStyle diffAddition, required RaftSlotStyle diffDeletion, required RaftSlotStyle action}) : super([group, card, title, meta, metaStart, metaEnd, summary, commentSummary, diffSummary, diffAddition, diffDeletion, action], RaftMessageAttachmentRecipe.slotNames);
  const RaftMessageAttachmentRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get group => slotAt(0); RaftSlotStyle get card => slotAt(1); RaftSlotStyle get title => slotAt(2); RaftSlotStyle get meta => slotAt(3); RaftSlotStyle get metaStart => slotAt(4); RaftSlotStyle get metaEnd => slotAt(5); RaftSlotStyle get summary => slotAt(6); RaftSlotStyle get commentSummary => slotAt(7); RaftSlotStyle get diffSummary => slotAt(8); RaftSlotStyle get diffAddition => slotAt(9); RaftSlotStyle get diffDeletion => slotAt(10); RaftSlotStyle get action => slotAt(11);
}
abstract final class RaftMessageAttachmentRecipe {
  static const String recipeName = 'messageAttachment';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftMessageAttachmentRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftMessageAttachmentRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(74);
}
