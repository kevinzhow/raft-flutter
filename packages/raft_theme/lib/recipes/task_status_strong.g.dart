// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftTaskStatusStrongRecipeStatus { backlog('backlog'), todo('todo'), inProgress('in-progress'), inReview('in-review'), done('done'), closed('closed'); const RaftTaskStatusStrongRecipeStatus(this.css); final String css; }
class RaftTaskStatusStrongRecipeStyle extends RaftRecipeSlots {
  RaftTaskStatusStrongRecipeStyle({required RaftSlotStyle base}) : super([base], RaftTaskStatusStrongRecipe.slotNames);
  const RaftTaskStatusStrongRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get base => slotAt(0);
}
abstract final class RaftTaskStatusStrongRecipe {
  static const String recipeName = 'taskStatusStrong';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftTaskStatusStrongRecipeStyle resolve({RaftTaskStatusStrongRecipeStatus? status, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftTaskStatusStrongRecipeStyle._(_r.eval([status?.css], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(113);
}
