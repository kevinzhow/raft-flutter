// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftToastRecipePlacement { bottomCenter('bottom-center'), bottomRight('bottom-right'), topCenter('top-center'), topRight('top-right'), none('none'); const RaftToastRecipePlacement(this.css); final String css; }
enum RaftToastRecipeStrategy { fixed('fixed'), absolute('absolute'); const RaftToastRecipeStrategy(this.css); final String css; }
enum RaftToastRecipeLayout { stacked('stacked'), inline('inline'); const RaftToastRecipeLayout(this.css); final String css; }
class RaftToastRecipeStyle extends RaftRecipeSlots {
  RaftToastRecipeStyle({required RaftSlotStyle viewport, required RaftSlotStyle positioner, required RaftSlotStyle root, required RaftSlotStyle content, required RaftSlotStyle icon, required RaftSlotStyle body, required RaftSlotStyle title, required RaftSlotStyle description, required RaftSlotStyle actions, required RaftSlotStyle progress, required RaftSlotStyle close, required RaftSlotStyle arrow}) : super([viewport, positioner, root, content, icon, body, title, description, actions, progress, close, arrow], RaftToastRecipe.slotNames);
  const RaftToastRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get viewport => slotAt(0); RaftSlotStyle get positioner => slotAt(1); RaftSlotStyle get root => slotAt(2); RaftSlotStyle get content => slotAt(3); RaftSlotStyle get icon => slotAt(4); RaftSlotStyle get body => slotAt(5); RaftSlotStyle get title => slotAt(6); RaftSlotStyle get description => slotAt(7); RaftSlotStyle get actions => slotAt(8); RaftSlotStyle get progress => slotAt(9); RaftSlotStyle get close => slotAt(10); RaftSlotStyle get arrow => slotAt(11);
}
abstract final class RaftToastRecipe {
  static const String recipeName = 'toastStyles';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftToastRecipeStyle resolve({RaftToastRecipePlacement? placement, RaftToastRecipeStrategy? strategy, RaftToastRecipeLayout? layout, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftToastRecipeStyle._(_r.eval([placement?.css, strategy?.css, layout?.css], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(102);
}
