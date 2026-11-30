// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftSearchMessageRecipeStyle extends RaftRecipeSlots {
  RaftSearchMessageRecipeStyle({required RaftSlotStyle message, required RaftSlotStyle messageHeader, required RaftSlotStyle messageBody, required RaftSlotStyle messageMeta, required RaftSlotStyle messageThreadMeta, required RaftSlotStyle messageSender, required RaftSlotStyle messageTimestamp, required RaftSlotStyle messageMatch}) : super([message, messageHeader, messageBody, messageMeta, messageThreadMeta, messageSender, messageTimestamp, messageMatch], RaftSearchMessageRecipe.slotNames);
  const RaftSearchMessageRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get message => slotAt(0); RaftSlotStyle get messageHeader => slotAt(1); RaftSlotStyle get messageBody => slotAt(2); RaftSlotStyle get messageMeta => slotAt(3); RaftSlotStyle get messageThreadMeta => slotAt(4); RaftSlotStyle get messageSender => slotAt(5); RaftSlotStyle get messageTimestamp => slotAt(6); RaftSlotStyle get messageMatch => slotAt(7);
}
abstract final class RaftSearchMessageRecipe {
  static const String recipeName = 'searchMessage';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftSearchMessageRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftSearchMessageRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(127);
}
