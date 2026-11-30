// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftMessageEmbedRecipeSize { item('item'), content('content'); const RaftMessageEmbedRecipeSize(this.css); final String css; }
class RaftMessageEmbedRecipeStyle extends RaftRecipeSlots {
  RaftMessageEmbedRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle header, required RaftSlotStyle content, required RaftSlotStyle footer}) : super([root, header, content, footer], RaftMessageEmbedRecipe.slotNames);
  const RaftMessageEmbedRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get header => slotAt(1); RaftSlotStyle get content => slotAt(2); RaftSlotStyle get footer => slotAt(3);
}
abstract final class RaftMessageEmbedRecipe {
  static const String recipeName = 'messageEmbed';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftMessageEmbedRecipeStyle resolve({RaftMessageEmbedRecipeSize? size, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftMessageEmbedRecipeStyle._(_r.eval([size?.css], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(37);
}
