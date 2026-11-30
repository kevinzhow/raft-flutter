// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftCommentRecipeStyle extends RaftRecipeSlots {
  RaftCommentRecipeStyle({required RaftSlotStyle margin, required RaftSlotStyle marginItem, required RaftSlotStyle card, required RaftSlotStyle cardTrigger, required RaftSlotStyle cardQuote, required RaftSlotStyle cardMeta, required RaftSlotStyle entry, required RaftSlotStyle entryHeader, required RaftSlotStyle entryAuthor, required RaftSlotStyle entryTime, required RaftSlotStyle entryBody, required RaftSlotStyle marker}) : super([margin, marginItem, card, cardTrigger, cardQuote, cardMeta, entry, entryHeader, entryAuthor, entryTime, entryBody, marker], RaftCommentRecipe.slotNames);
  const RaftCommentRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get margin => slotAt(0); RaftSlotStyle get marginItem => slotAt(1); RaftSlotStyle get card => slotAt(2); RaftSlotStyle get cardTrigger => slotAt(3); RaftSlotStyle get cardQuote => slotAt(4); RaftSlotStyle get cardMeta => slotAt(5); RaftSlotStyle get entry => slotAt(6); RaftSlotStyle get entryHeader => slotAt(7); RaftSlotStyle get entryAuthor => slotAt(8); RaftSlotStyle get entryTime => slotAt(9); RaftSlotStyle get entryBody => slotAt(10); RaftSlotStyle get marker => slotAt(11);
}
abstract final class RaftCommentRecipe {
  static const String recipeName = 'comment';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftCommentRecipeStyle resolve({bool? clamp, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftCommentRecipeStyle._(_r.eval([clamp?.toString()], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(139);
}
