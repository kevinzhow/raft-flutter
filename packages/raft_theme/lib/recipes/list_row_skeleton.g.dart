// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftListRowSkeletonRecipeStyle extends RaftRecipeSlots {
  RaftListRowSkeletonRecipeStyle({required RaftSlotStyle row, required RaftSlotStyle avatar, required RaftSlotStyle icon, required RaftSlotStyle bar, required RaftSlotStyle titleBar, required RaftSlotStyle descriptionBar, required RaftSlotStyle metaBar}) : super([row, avatar, icon, bar, titleBar, descriptionBar, metaBar], RaftListRowSkeletonRecipe.slotNames);
  const RaftListRowSkeletonRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get row => slotAt(0); RaftSlotStyle get avatar => slotAt(1); RaftSlotStyle get icon => slotAt(2); RaftSlotStyle get bar => slotAt(3); RaftSlotStyle get titleBar => slotAt(4); RaftSlotStyle get descriptionBar => slotAt(5); RaftSlotStyle get metaBar => slotAt(6);
}
abstract final class RaftListRowSkeletonRecipe {
  static const String recipeName = 'listRowSkeleton';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftListRowSkeletonRecipeStyle resolve({RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftListRowSkeletonRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(131);
}
