// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftPreviewCardRecipeSize { profile('profile'), item('item'); const RaftPreviewCardRecipeSize(this.css); final String css; }
class RaftPreviewCardRecipeStyle extends RaftRecipeSlots {
  RaftPreviewCardRecipeStyle({required RaftSlotStyle trigger, required RaftSlotStyle positioner, required RaftSlotStyle popup, required RaftSlotStyle header, required RaftSlotStyle separator, required RaftSlotStyle title, required RaftSlotStyle description, required RaftSlotStyle arrow}) : super([trigger, positioner, popup, header, separator, title, description, arrow], RaftPreviewCardRecipe.slotNames);
  const RaftPreviewCardRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get trigger => slotAt(0); RaftSlotStyle get positioner => slotAt(1); RaftSlotStyle get popup => slotAt(2); RaftSlotStyle get header => slotAt(3); RaftSlotStyle get separator => slotAt(4); RaftSlotStyle get title => slotAt(5); RaftSlotStyle get description => slotAt(6); RaftSlotStyle get arrow => slotAt(7);
}
abstract final class RaftPreviewCardRecipe {
  static const String recipeName = 'previewCard';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftPreviewCardRecipeStyle resolve({RaftPreviewCardRecipeSize? size, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftPreviewCardRecipeStyle._(_r.eval([size?.css], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(40);
}
