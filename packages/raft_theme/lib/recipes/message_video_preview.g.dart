// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftMessageVideoPreviewRecipeStyle extends RaftRecipeSlots {
  RaftMessageVideoPreviewRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle media, required RaftSlotStyle fallback, required RaftSlotStyle failureContent, required RaftSlotStyle failureIcon, required RaftSlotStyle failureTitle, required RaftSlotStyle failureAction, required RaftSlotStyle action}) : super([root, media, fallback, failureContent, failureIcon, failureTitle, failureAction, action], RaftMessageVideoPreviewRecipe.slotNames);
  const RaftMessageVideoPreviewRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get media => slotAt(1); RaftSlotStyle get fallback => slotAt(2); RaftSlotStyle get failureContent => slotAt(3); RaftSlotStyle get failureIcon => slotAt(4); RaftSlotStyle get failureTitle => slotAt(5); RaftSlotStyle get failureAction => slotAt(6); RaftSlotStyle get action => slotAt(7);
}
abstract final class RaftMessageVideoPreviewRecipe {
  static const String recipeName = 'messageVideoPreview';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftMessageVideoPreviewRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftMessageVideoPreviewRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(79);
}
