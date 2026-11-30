// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftDescriptionListRecipeDirection { vertical('vertical'), horizontal('horizontal'), inline('inline'); const RaftDescriptionListRecipeDirection(this.css); final String css; }
class RaftDescriptionListRecipeStyle extends RaftRecipeSlots {
  RaftDescriptionListRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle item, required RaftSlotStyle term, required RaftSlotStyle details}) : super([root, item, term, details], RaftDescriptionListRecipe.slotNames);
  const RaftDescriptionListRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get item => slotAt(1); RaftSlotStyle get term => slotAt(2); RaftSlotStyle get details => slotAt(3);
}
abstract final class RaftDescriptionListRecipe {
  static const String recipeName = 'descriptionList';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftDescriptionListRecipeStyle resolve({RaftDescriptionListRecipeDirection? direction, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftDescriptionListRecipeStyle._(_r.eval([direction?.css], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(59);
}
