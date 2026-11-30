// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftSegmentedControlRecipeVariant { default_('default'), onFrame('on-frame'); const RaftSegmentedControlRecipeVariant(this.css); final String css; }
enum RaftSegmentedControlRecipeIconsOnlyBelow { xs('xs'), sm('sm'), md('md'), lg('lg'), xl('xl'), v2xl('2xl'); const RaftSegmentedControlRecipeIconsOnlyBelow(this.css); final String css; }
class RaftSegmentedControlRecipeStyle extends RaftRecipeSlots {
  RaftSegmentedControlRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle item, required RaftSlotStyle label, required RaftSlotStyle count}) : super([root, item, label, count], RaftSegmentedControlRecipe.slotNames);
  const RaftSegmentedControlRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get item => slotAt(1); RaftSlotStyle get label => slotAt(2); RaftSlotStyle get count => slotAt(3);
}
abstract final class RaftSegmentedControlRecipe {
  static const String recipeName = 'segmentedControl';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftSegmentedControlRecipeStyle resolve({RaftSegmentedControlRecipeVariant? variant, RaftSegmentedControlRecipeIconsOnlyBelow? iconsOnlyBelow, bool? inFitToolbar, bool? iconsOnlyMeasured, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftSegmentedControlRecipeStyle._(_r.eval([variant?.css, iconsOnlyBelow?.css, inFitToolbar?.toString(), iconsOnlyMeasured?.toString()], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(54);
}
