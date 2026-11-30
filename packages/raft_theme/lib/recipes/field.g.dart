// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftFieldRecipeSize { sm('sm'), md('md'); const RaftFieldRecipeSize(this.css); final String css; }
class RaftFieldRecipeStyle extends RaftRecipeSlots {
  RaftFieldRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle item, required RaftSlotStyle label, required RaftSlotStyle description, required RaftSlotStyle error}) : super([root, item, label, description, error], RaftFieldRecipe.slotNames);
  const RaftFieldRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get item => slotAt(1); RaftSlotStyle get label => slotAt(2); RaftSlotStyle get description => slotAt(3); RaftSlotStyle get error => slotAt(4);
}
abstract final class RaftFieldRecipe {
  static const String recipeName = 'field';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftFieldRecipeStyle resolve({RaftFieldRecipeSize? size, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftFieldRecipeStyle._(_r.eval([size?.css], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(43);
}
