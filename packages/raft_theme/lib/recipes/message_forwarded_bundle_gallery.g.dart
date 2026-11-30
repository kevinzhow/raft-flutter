// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftMessageForwardedBundleGalleryRecipeCount { v1('1'), v2('2'), v3('3'); const RaftMessageForwardedBundleGalleryRecipeCount(this.css); final String css; }
class RaftMessageForwardedBundleGalleryRecipeStyle extends RaftRecipeSlots {
  RaftMessageForwardedBundleGalleryRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle row, required RaftSlotStyle tile}) : super([root, row, tile], RaftMessageForwardedBundleGalleryRecipe.slotNames);
  const RaftMessageForwardedBundleGalleryRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get row => slotAt(1); RaftSlotStyle get tile => slotAt(2);
}
abstract final class RaftMessageForwardedBundleGalleryRecipe {
  static const String recipeName = 'messageForwardedBundleGallery';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftMessageForwardedBundleGalleryRecipeStyle resolve({RaftMessageForwardedBundleGalleryRecipeCount? count, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftMessageForwardedBundleGalleryRecipeStyle._(_r.eval([count?.css], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(78);
}
