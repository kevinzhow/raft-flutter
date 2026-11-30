// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftInputGroupRecipeSize { md('md'), lg('lg'); const RaftInputGroupRecipeSize(this.css); final String css; }
enum RaftInputGroupRecipeAlign { inlineStart('inline-start'), inlineEnd('inline-end'); const RaftInputGroupRecipeAlign(this.css); final String css; }
enum RaftInputGroupRecipeVariant { default_('default'), container('container'); const RaftInputGroupRecipeVariant(this.css); final String css; }
class RaftInputGroupRecipeStyle extends RaftRecipeSlots {
  RaftInputGroupRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle addon, required RaftSlotStyle text, required RaftSlotStyle textInner, required RaftSlotStyle control}) : super([root, addon, text, textInner, control], RaftInputGroupRecipe.slotNames);
  const RaftInputGroupRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get addon => slotAt(1); RaftSlotStyle get text => slotAt(2); RaftSlotStyle get textInner => slotAt(3); RaftSlotStyle get control => slotAt(4);
}
abstract final class RaftInputGroupRecipe {
  static const String recipeName = 'inputGroup';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftInputGroupRecipeStyle resolve({RaftInputGroupRecipeSize? size, RaftInputGroupRecipeAlign? align, RaftInputGroupRecipeVariant? variant, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftInputGroupRecipeStyle._(_r.eval([size?.css, align?.css, variant?.css], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(44);
}
