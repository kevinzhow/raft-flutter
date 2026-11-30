// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftBadgeRecipeAppearance { solid('solid'), soft('soft'), outline('outline'); const RaftBadgeRecipeAppearance(this.css); final String css; }
enum RaftBadgeRecipeVariant { default_('default'), primary('primary'), you('you'), busy('busy'), information('information'), muted('muted'), accent('accent'), success('success'), warning('warning'), danger('danger'); const RaftBadgeRecipeVariant(this.css); final String css; }
class RaftBadgeRecipeStyle extends RaftRecipeSlots {
  RaftBadgeRecipeStyle({required RaftSlotStyle root}) : super([root], RaftBadgeRecipe.slotNames);
  const RaftBadgeRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
}
abstract final class RaftBadgeRecipe {
  static const String recipeName = 'badge';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftBadgeRecipeStyle resolve({RaftBadgeRecipeAppearance? appearance, RaftBadgeRecipeVariant? variant, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftBadgeRecipeStyle._(_r.eval([appearance?.css, variant?.css], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(14);
}
