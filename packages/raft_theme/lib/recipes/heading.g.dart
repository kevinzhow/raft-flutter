// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftHeadingRecipeLevel { v1('1'), v2('2'), v3('3'), v4('4'), v5('5'), v6('6'); const RaftHeadingRecipeLevel(this.css); final String css; }
enum RaftHeadingRecipeVariant { default_('default'), primary('primary'), information('information'), muted('muted'), placeholder('placeholder'), accent('accent'), success('success'), warning('warning'), danger('danger'); const RaftHeadingRecipeVariant(this.css); final String css; }
class RaftHeadingRecipeStyle extends RaftRecipeSlots {
  RaftHeadingRecipeStyle({required RaftSlotStyle base}) : super([base], RaftHeadingRecipe.slotNames);
  const RaftHeadingRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get base => slotAt(0);
}
abstract final class RaftHeadingRecipe {
  static const String recipeName = 'heading';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftHeadingRecipeStyle resolve({RaftHeadingRecipeLevel? level, RaftHeadingRecipeVariant? variant, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftHeadingRecipeStyle._(_r.eval([level?.css, variant?.css], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(85);
}
