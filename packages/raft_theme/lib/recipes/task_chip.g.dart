// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftTaskChipRecipeStatus { backlog('backlog'), todo('todo'), inProgress('in-progress'), inReview('in-review'), done('done'), closed('closed'); const RaftTaskChipRecipeStatus(this.css); final String css; }
enum RaftTaskChipRecipeVariant { default_('default'), inline('inline'); const RaftTaskChipRecipeVariant(this.css); final String css; }
enum RaftTaskChipRecipeSize { default_('default'), sm('sm'); const RaftTaskChipRecipeSize(this.css); final String css; }
class RaftTaskChipRecipeStyle extends RaftRecipeSlots {
  RaftTaskChipRecipeStyle({required RaftSlotStyle root}) : super([root], RaftTaskChipRecipe.slotNames);
  const RaftTaskChipRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
}
abstract final class RaftTaskChipRecipe {
  static const String recipeName = 'taskChip';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftTaskChipRecipeStyle resolve({RaftTaskChipRecipeStatus? status, RaftTaskChipRecipeVariant? variant, RaftTaskChipRecipeSize? size, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftTaskChipRecipeStyle._(_r.eval([status?.css, variant?.css, size?.css], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(120);
}
