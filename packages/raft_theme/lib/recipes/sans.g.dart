// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftSansRecipeSize { large('large'), body('body'), small('small'), caption('caption'), group('group'); const RaftSansRecipeSize(this.css); final String css; }
enum RaftSansRecipeVariant { default_('default'), primary('primary'), information('information'), muted('muted'), placeholder('placeholder'), accent('accent'), success('success'), warning('warning'), danger('danger'); const RaftSansRecipeVariant(this.css); final String css; }
class RaftSansRecipeStyle extends RaftRecipeSlots {
  RaftSansRecipeStyle({required RaftSlotStyle base}) : super([base], RaftSansRecipe.slotNames);
  const RaftSansRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get base => slotAt(0);
}
abstract final class RaftSansRecipe {
  static const String recipeName = 'sans';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftSansRecipeStyle resolve({RaftSansRecipeSize? size, RaftSansRecipeVariant? variant, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftSansRecipeStyle._(_r.eval([size?.css, variant?.css], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(86);
}
