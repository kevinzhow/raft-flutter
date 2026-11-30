// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftBannerRecipeStatus { default_('default'), destructive('destructive'), warning('warning'), info('info'), success('success'); const RaftBannerRecipeStatus(this.css); final String css; }
enum RaftBannerRecipeSize { sm('sm'), md('md'), lg('lg'); const RaftBannerRecipeSize(this.css); final String css; }
class RaftBannerRecipeStyle extends RaftRecipeSlots {
  RaftBannerRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle title, required RaftSlotStyle description, required RaftSlotStyle action, required RaftSlotStyle close}) : super([root, title, description, action, close], RaftBannerRecipe.slotNames);
  const RaftBannerRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get title => slotAt(1); RaftSlotStyle get description => slotAt(2); RaftSlotStyle get action => slotAt(3); RaftSlotStyle get close => slotAt(4);
}
abstract final class RaftBannerRecipe {
  static const String recipeName = 'banner';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftBannerRecipeStyle resolve({RaftBannerRecipeStatus? status, RaftBannerRecipeSize? size, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftBannerRecipeStyle._(_r.eval([status?.css, size?.css], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(99);
}
