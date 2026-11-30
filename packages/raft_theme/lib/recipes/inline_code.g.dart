// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftInlineCodeRecipeAppearance { default_('default'), message('message'); const RaftInlineCodeRecipeAppearance(this.css); final String css; }
class RaftInlineCodeRecipeStyle extends RaftRecipeSlots {
  RaftInlineCodeRecipeStyle({required RaftSlotStyle root}) : super([root], RaftInlineCodeRecipe.slotNames);
  const RaftInlineCodeRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
}
abstract final class RaftInlineCodeRecipe {
  static const String recipeName = 'inlineCode';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftInlineCodeRecipeStyle resolve({RaftInlineCodeRecipeAppearance? appearance, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftInlineCodeRecipeStyle._(_r.eval([appearance?.css], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(62);
}
