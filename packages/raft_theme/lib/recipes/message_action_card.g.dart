// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftMessageActionCardRecipeTone { neutral('neutral'), primary('primary'), information('information'), accent('accent'), success('success'), warning('warning'), danger('danger'); const RaftMessageActionCardRecipeTone(this.css); final String css; }
class RaftMessageActionCardRecipeStyle extends RaftRecipeSlots {
  RaftMessageActionCardRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle header, required RaftSlotStyle headerIcon, required RaftSlotStyle headerTitle, required RaftSlotStyle headerDescription, required RaftSlotStyle headerMeta, required RaftSlotStyle headerStatus, required RaftSlotStyle status, required RaftSlotStyle collapseTrigger}) : super([root, header, headerIcon, headerTitle, headerDescription, headerMeta, headerStatus, status, collapseTrigger], RaftMessageActionCardRecipe.slotNames);
  const RaftMessageActionCardRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get header => slotAt(1); RaftSlotStyle get headerIcon => slotAt(2); RaftSlotStyle get headerTitle => slotAt(3); RaftSlotStyle get headerDescription => slotAt(4); RaftSlotStyle get headerMeta => slotAt(5); RaftSlotStyle get headerStatus => slotAt(6); RaftSlotStyle get status => slotAt(7); RaftSlotStyle get collapseTrigger => slotAt(8);
}
abstract final class RaftMessageActionCardRecipe {
  static const String recipeName = 'messageActionCard';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftMessageActionCardRecipeStyle resolve({RaftMessageActionCardRecipeTone? tone, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftMessageActionCardRecipeStyle._(_r.eval([tone?.css], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(72);
}
