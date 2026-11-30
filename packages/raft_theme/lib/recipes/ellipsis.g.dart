// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftEllipsisRecipeStyle extends RaftRecipeSlots {
  RaftEllipsisRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle text, required RaftSlotStyle content, required RaftSlotStyle spacer, required RaftSlotStyle after}) : super([root, text, content, spacer, after], RaftEllipsisRecipe.slotNames);
  const RaftEllipsisRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get text => slotAt(1); RaftSlotStyle get content => slotAt(2); RaftSlotStyle get spacer => slotAt(3); RaftSlotStyle get after => slotAt(4);
}
abstract final class RaftEllipsisRecipe {
  static const String recipeName = 'ellipsis';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftEllipsisRecipeStyle resolve({bool? multiline, bool? expanded, bool? clickable, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftEllipsisRecipeStyle._(_r.eval([multiline?.toString(), expanded?.toString(), clickable?.toString()], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(141);
}
