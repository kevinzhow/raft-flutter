// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftComposerToolbarLabelRecipeStyle extends RaftRecipeSlots {
  RaftComposerToolbarLabelRecipeStyle({required RaftSlotStyle root}) : super([root], RaftComposerToolbarLabelRecipe.slotNames);
  const RaftComposerToolbarLabelRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
}
abstract final class RaftComposerToolbarLabelRecipe {
  static const String recipeName = 'composerToolbarLabel';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftComposerToolbarLabelRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftComposerToolbarLabelRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(96);
}
