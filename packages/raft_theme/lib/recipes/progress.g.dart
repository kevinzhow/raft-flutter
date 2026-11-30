// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftProgressRecipeVariant { primary('primary'), information('information'), accent('accent'), success('success'), warning('warning'), danger('danger'); const RaftProgressRecipeVariant(this.css); final String css; }
enum RaftProgressRecipeSize { sm('sm'), md('md'), lg('lg'); const RaftProgressRecipeSize(this.css); final String css; }
class RaftProgressRecipeStyle extends RaftRecipeSlots {
  RaftProgressRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle header, required RaftSlotStyle label, required RaftSlotStyle value, required RaftSlotStyle track, required RaftSlotStyle indicator}) : super([root, header, label, value, track, indicator], RaftProgressRecipe.slotNames);
  const RaftProgressRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get header => slotAt(1); RaftSlotStyle get label => slotAt(2); RaftSlotStyle get value => slotAt(3); RaftSlotStyle get track => slotAt(4); RaftSlotStyle get indicator => slotAt(5);
}
abstract final class RaftProgressRecipe {
  static const String recipeName = 'progress';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftProgressRecipeStyle resolve({RaftProgressRecipeVariant? variant, RaftProgressRecipeSize? size, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftProgressRecipeStyle._(_r.eval([variant?.css, size?.css], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(80);
}
