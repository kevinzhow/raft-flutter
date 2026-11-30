// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftAppLinkCardRecipeStyle extends RaftRecipeSlots {
  RaftAppLinkCardRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle placeholderLine, required RaftSlotStyle placeholderButton}) : super([root, placeholderLine, placeholderButton], RaftAppLinkCardRecipe.slotNames);
  const RaftAppLinkCardRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get placeholderLine => slotAt(1); RaftSlotStyle get placeholderButton => slotAt(2);
}
abstract final class RaftAppLinkCardRecipe {
  static const String recipeName = 'appLinkCard';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftAppLinkCardRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftAppLinkCardRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(133);
}
