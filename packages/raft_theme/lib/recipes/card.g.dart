// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftCardRecipeVariant { default_('default'), option('option'), inset('inset'); const RaftCardRecipeVariant(this.css); final String css; }
class RaftCardRecipeStyle extends RaftRecipeSlots {
  RaftCardRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle header, required RaftSlotStyle title, required RaftSlotStyle leading, required RaftSlotStyle description, required RaftSlotStyle trailing, required RaftSlotStyle content, required RaftSlotStyle footer}) : super([root, header, title, leading, description, trailing, content, footer], RaftCardRecipe.slotNames);
  const RaftCardRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get header => slotAt(1); RaftSlotStyle get title => slotAt(2); RaftSlotStyle get leading => slotAt(3); RaftSlotStyle get description => slotAt(4); RaftSlotStyle get trailing => slotAt(5); RaftSlotStyle get content => slotAt(6); RaftSlotStyle get footer => slotAt(7);
}
abstract final class RaftCardRecipe {
  static const String recipeName = 'card';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftCardRecipeStyle resolve({RaftCardRecipeVariant? variant, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftCardRecipeStyle._(_r.eval([variant?.css], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(17);
}
