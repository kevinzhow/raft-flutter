// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftPanelNoticeRecipeStatus { default_('default'), warning('warning'), destructive('destructive'), info('info'), success('success'); const RaftPanelNoticeRecipeStatus(this.css); final String css; }
class RaftPanelNoticeRecipeStyle extends RaftRecipeSlots {
  RaftPanelNoticeRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle content, required RaftSlotStyle actions}) : super([root, content, actions], RaftPanelNoticeRecipe.slotNames);
  const RaftPanelNoticeRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get content => slotAt(1); RaftSlotStyle get actions => slotAt(2);
}
abstract final class RaftPanelNoticeRecipe {
  static const String recipeName = 'panelNotice';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftPanelNoticeRecipeStyle resolve({RaftPanelNoticeRecipeStatus? status, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftPanelNoticeRecipeStyle._(_r.eval([status?.css], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(108);
}
