// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftMessageImageGalleryRecipeCount { v1('1'), v2('2'), v3('3'); const RaftMessageImageGalleryRecipeCount(this.css); final String css; }
enum RaftMessageImageGalleryRecipeFit { cover('cover'), contain('contain'); const RaftMessageImageGalleryRecipeFit(this.css); final String css; }
class RaftMessageImageGalleryRecipeStyle extends RaftRecipeSlots {
  RaftMessageImageGalleryRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle row, required RaftSlotStyle item, required RaftSlotStyle media, required RaftSlotStyle overlay, required RaftSlotStyle preview, required RaftSlotStyle action}) : super([root, row, item, media, overlay, preview, action], RaftMessageImageGalleryRecipe.slotNames);
  const RaftMessageImageGalleryRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get row => slotAt(1); RaftSlotStyle get item => slotAt(2); RaftSlotStyle get media => slotAt(3); RaftSlotStyle get overlay => slotAt(4); RaftSlotStyle get preview => slotAt(5); RaftSlotStyle get action => slotAt(6);
}
abstract final class RaftMessageImageGalleryRecipe {
  static const String recipeName = 'messageImageGallery';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftMessageImageGalleryRecipeStyle resolve({RaftMessageImageGalleryRecipeCount? count, bool? single, bool? laidOut, RaftMessageImageGalleryRecipeFit? fit, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftMessageImageGalleryRecipeStyle._(_r.eval([count?.css, single?.toString(), laidOut?.toString(), fit?.css], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(75);
}
