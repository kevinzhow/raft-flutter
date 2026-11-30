// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftStatusRecipeVariant { default_('default'), primary('primary'), information('information'), muted('muted'), accent('accent'), success('success'), warning('warning'), danger('danger'); const RaftStatusRecipeVariant(this.css); final String css; }
enum RaftStatusRecipeSize { xs('xs'), sm('sm'), md('md'), lg('lg'); const RaftStatusRecipeSize(this.css); final String css; }
class RaftStatusRecipeStyle extends RaftRecipeSlots {
  RaftStatusRecipeStyle({required RaftSlotStyle root}) : super([root], RaftStatusRecipe.slotNames);
  const RaftStatusRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
}
abstract final class RaftStatusRecipe {
  static const String recipeName = 'status';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftStatusRecipeStyle resolve({RaftStatusRecipeVariant? variant, RaftStatusRecipeSize? size, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftStatusRecipeStyle._(_r.eval([variant?.css, size?.css], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(19);
}
