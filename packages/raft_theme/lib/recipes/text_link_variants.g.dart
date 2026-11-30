// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftTextLinkRecipeVariant { muted('muted'), strong('strong'); const RaftTextLinkRecipeVariant(this.css); final String css; }
class RaftTextLinkRecipeStyle extends RaftRecipeSlots {
  RaftTextLinkRecipeStyle({required RaftSlotStyle base}) : super([base], RaftTextLinkRecipe.slotNames);
  const RaftTextLinkRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get base => slotAt(0);
}
abstract final class RaftTextLinkRecipe {
  static const String recipeName = 'textLinkVariants';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftTextLinkRecipeStyle resolve({RaftTextLinkRecipeVariant? variant, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftTextLinkRecipeStyle._(_r.eval([variant?.css], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(4);
}
