// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftWebSelectionRowRecipeStyle extends RaftRecipeSlots {
  RaftWebSelectionRowRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle leading, required RaftSlotStyle label, required RaftSlotStyle indicator}) : super([root, leading, label, indicator], RaftWebSelectionRowRecipe.slotNames);
  const RaftWebSelectionRowRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get leading => slotAt(1); RaftSlotStyle get label => slotAt(2); RaftSlotStyle get indicator => slotAt(3);
}
abstract final class RaftWebSelectionRowRecipe {
  static const String recipeName = 'webSelectionRow';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftWebSelectionRowRecipeStyle resolve({bool? checked, bool? disabled, bool? italic, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftWebSelectionRowRecipeStyle._(_r.eval([checked?.toString(), disabled?.toString(), italic?.toString()], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(153);
}
