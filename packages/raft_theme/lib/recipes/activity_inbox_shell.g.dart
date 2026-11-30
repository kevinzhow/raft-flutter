// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftActivityInboxShellRecipeStyle extends RaftRecipeSlots {
  RaftActivityInboxShellRecipeStyle({required RaftSlotStyle panel, required RaftSlotStyle frame, required RaftSlotStyle viewport, required RaftSlotStyle loadingMore}) : super([panel, frame, viewport, loadingMore], RaftActivityInboxShellRecipe.slotNames);
  const RaftActivityInboxShellRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get panel => slotAt(0); RaftSlotStyle get frame => slotAt(1); RaftSlotStyle get viewport => slotAt(2); RaftSlotStyle get loadingMore => slotAt(3);
}
abstract final class RaftActivityInboxShellRecipe {
  static const String recipeName = 'activityInboxShell';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftActivityInboxShellRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftActivityInboxShellRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(121);
}
