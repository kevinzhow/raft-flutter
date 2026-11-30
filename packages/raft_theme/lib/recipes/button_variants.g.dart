// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftButtonRecipeVariant { primary('primary'), accent('accent'), warning('warning'), danger('danger'), default_('default'), outline('outline'), information('information'), muted('muted'), success('success'), dangerSecondary('danger-secondary'), dangerOutline('danger-outline'), ghost('ghost'), onFrame('on-frame'); const RaftButtonRecipeVariant(this.css); final String css; }
enum RaftButtonRecipeSize { xs('xs'), sm('sm'), md('md'), lg('lg'), xl('xl'), iconXs('icon-xs'), iconSm('icon-sm'), iconMd('icon-md'), iconLg('icon-lg'); const RaftButtonRecipeSize(this.css); final String css; }
class RaftButtonRecipeStyle extends RaftRecipeSlots {
  RaftButtonRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle content, required RaftSlotStyle loadingIndicator}) : super([root, content, loadingIndicator], RaftButtonRecipe.slotNames);
  const RaftButtonRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get content => slotAt(1); RaftSlotStyle get loadingIndicator => slotAt(2);
}
abstract final class RaftButtonRecipe {
  static const String recipeName = 'buttonVariants';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftButtonRecipeStyle resolve({RaftButtonRecipeVariant? variant, RaftButtonRecipeSize? size, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftButtonRecipeStyle._(_r.eval([variant?.css, size?.css], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(1);
}
