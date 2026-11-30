// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftCopyableCodeRecipeSize { sm('sm'), md('md'); const RaftCopyableCodeRecipeSize(this.css); final String css; }
class RaftCopyableCodeRecipeStyle extends RaftRecipeSlots {
  RaftCopyableCodeRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle code, required RaftSlotStyle codeInner, required RaftSlotStyle action, required RaftSlotStyle iconSwap}) : super([root, code, codeInner, action, iconSwap], RaftCopyableCodeRecipe.slotNames);
  const RaftCopyableCodeRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get code => slotAt(1); RaftSlotStyle get codeInner => slotAt(2); RaftSlotStyle get action => slotAt(3); RaftSlotStyle get iconSwap => slotAt(4);
}
abstract final class RaftCopyableCodeRecipe {
  static const String recipeName = 'copyableCode';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftCopyableCodeRecipeStyle resolve({RaftCopyableCodeRecipeSize? size, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftCopyableCodeRecipeStyle._(_r.eval([size?.css], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(21);
}
