// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftComposerRecipeStyle extends RaftRecipeSlots {
  RaftComposerRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle inputFrame, required RaftSlotStyle input, required RaftSlotStyle toolbar, required RaftSlotStyle actions, required RaftSlotStyle meta, required RaftSlotStyle iconButton, required RaftSlotStyle submit}) : super([root, inputFrame, input, toolbar, actions, meta, iconButton, submit], RaftComposerRecipe.slotNames);
  const RaftComposerRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get inputFrame => slotAt(1); RaftSlotStyle get input => slotAt(2); RaftSlotStyle get toolbar => slotAt(3); RaftSlotStyle get actions => slotAt(4); RaftSlotStyle get meta => slotAt(5); RaftSlotStyle get iconButton => slotAt(6); RaftSlotStyle get submit => slotAt(7);
}
abstract final class RaftComposerRecipe {
  static const String recipeName = 'composer';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftComposerRecipeStyle resolve({bool? icon, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftComposerRecipeStyle._(_r.eval([icon?.toString()], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(90);
}
