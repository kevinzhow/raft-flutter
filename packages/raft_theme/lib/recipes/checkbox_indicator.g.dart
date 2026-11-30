// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftCheckboxIndicatorRecipeShape { square('square'), circle('circle'); const RaftCheckboxIndicatorRecipeShape(this.css); final String css; }
class RaftCheckboxIndicatorRecipeStyle extends RaftRecipeSlots {
  RaftCheckboxIndicatorRecipeStyle({required RaftSlotStyle root}) : super([root], RaftCheckboxIndicatorRecipe.slotNames);
  const RaftCheckboxIndicatorRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
}
abstract final class RaftCheckboxIndicatorRecipe {
  static const String recipeName = 'checkboxIndicator';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftCheckboxIndicatorRecipeStyle resolve({RaftCheckboxIndicatorRecipeShape? shape, bool? checked, bool? disabled, bool? previewOnHover, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftCheckboxIndicatorRecipeStyle._(_r.eval([shape?.css, checked?.toString(), disabled?.toString(), previewOnHover?.toString()], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(22);
}
