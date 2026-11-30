// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftMeterRecipeSize { sm('sm'), md('md'); const RaftMeterRecipeSize(this.css); final String css; }
class RaftMeterRecipeStyle extends RaftRecipeSlots {
  RaftMeterRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle header, required RaftSlotStyle label, required RaftSlotStyle value, required RaftSlotStyle track, required RaftSlotStyle indicator}) : super([root, header, label, value, track, indicator], RaftMeterRecipe.slotNames);
  const RaftMeterRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get header => slotAt(1); RaftSlotStyle get label => slotAt(2); RaftSlotStyle get value => slotAt(3); RaftSlotStyle get track => slotAt(4); RaftSlotStyle get indicator => slotAt(5);
}
abstract final class RaftMeterRecipe {
  static const String recipeName = 'meter';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftMeterRecipeStyle resolve({bool? warning, RaftMeterRecipeSize? size, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftMeterRecipeStyle._(_r.eval([warning?.toString(), size?.css], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(143);
}
