// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftMessageRepliesRecipeStyle extends RaftRecipeSlots {
  RaftMessageRepliesRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle summary, required RaftSlotStyle summaryItem, required RaftSlotStyle reply, required RaftSlotStyle sender, required RaftSlotStyle content, required RaftSlotStyle time}) : super([root, summary, summaryItem, reply, sender, content, time], RaftMessageRepliesRecipe.slotNames);
  const RaftMessageRepliesRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get summary => slotAt(1); RaftSlotStyle get summaryItem => slotAt(2); RaftSlotStyle get reply => slotAt(3); RaftSlotStyle get sender => slotAt(4); RaftSlotStyle get content => slotAt(5); RaftSlotStyle get time => slotAt(6);
}
abstract final class RaftMessageRepliesRecipe {
  static const String recipeName = 'messageReplies';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftMessageRepliesRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftMessageRepliesRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(71);
}
