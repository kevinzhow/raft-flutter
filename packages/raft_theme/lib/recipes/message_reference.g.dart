// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftMessageReferenceRecipeVariant { primary('primary'), secondary('secondary'), accent('accent'), muted('muted'), info('info'), link('link'), pending('pending'), unavailable('unavailable'); const RaftMessageReferenceRecipeVariant(this.css); final String css; }
class RaftMessageReferenceRecipeStyle extends RaftRecipeSlots {
  RaftMessageReferenceRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle chipLabel, required RaftSlotStyle suffix, required RaftSlotStyle icon, required RaftSlotStyle indicator, required RaftSlotStyle readMark}) : super([root, chipLabel, suffix, icon, indicator, readMark], RaftMessageReferenceRecipe.slotNames);
  const RaftMessageReferenceRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get chipLabel => slotAt(1); RaftSlotStyle get suffix => slotAt(2); RaftSlotStyle get icon => slotAt(3); RaftSlotStyle get indicator => slotAt(4); RaftSlotStyle get readMark => slotAt(5);
}
abstract final class RaftMessageReferenceRecipe {
  static const String recipeName = 'messageReference';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftMessageReferenceRecipeStyle resolve({RaftMessageReferenceRecipeVariant? variant, bool? capped, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftMessageReferenceRecipeStyle._(_r.eval([variant?.css, capped?.toString()], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(64);
}
