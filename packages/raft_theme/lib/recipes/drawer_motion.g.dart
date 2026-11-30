// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftDrawerMotionRecipeSide { down('down'), up('up'), left('left'), right('right'); const RaftDrawerMotionRecipeSide(this.css); final String css; }
enum RaftDrawerMotionRecipeAxis { x('x'), y('y'); const RaftDrawerMotionRecipeAxis(this.css); final String css; }
class RaftDrawerMotionRecipeStyle extends RaftRecipeSlots {
  RaftDrawerMotionRecipeStyle({required RaftSlotStyle overlay, required RaftSlotStyle popup, required RaftSlotStyle content, required RaftSlotStyle swipeHandle}) : super([overlay, popup, content, swipeHandle], RaftDrawerMotionRecipe.slotNames);
  const RaftDrawerMotionRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get overlay => slotAt(0); RaftSlotStyle get popup => slotAt(1); RaftSlotStyle get content => slotAt(2); RaftSlotStyle get swipeHandle => slotAt(3);
}
abstract final class RaftDrawerMotionRecipe {
  static const String recipeName = 'drawerMotion';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftDrawerMotionRecipeStyle resolve({RaftDrawerMotionRecipeSide? side, RaftDrawerMotionRecipeAxis? axis, bool? snapPoints, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftDrawerMotionRecipeStyle._(_r.eval([side?.css, axis?.css, snapPoints?.toString()], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(12);
}
