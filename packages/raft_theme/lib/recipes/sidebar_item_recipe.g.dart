// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftSidebarItemRecipeStyle extends RaftRecipeSlots {
  RaftSidebarItemRecipeStyle({required RaftSlotStyle sidebarItem, required RaftSlotStyle sidebarItemIcon, required RaftSlotStyle sidebarItemChannelIcon, required RaftSlotStyle sidebarItemContent, required RaftSlotStyle sidebarItemTitle, required RaftSlotStyle sidebarItemSubtitle, required RaftSlotStyle sidebarItemMeta, required RaftSlotStyle sidebarItemStatus, required RaftSlotStyle sidebarItemIndicator, required RaftSlotStyle sidebarItemMetaIcon, required RaftSlotStyle sidebarItemAside, required RaftSlotStyle sidebarItemCount, required RaftSlotStyle sidebarItemCountSeparator, required RaftSlotStyle sidebarItemThreadCount}) : super([sidebarItem, sidebarItemIcon, sidebarItemChannelIcon, sidebarItemContent, sidebarItemTitle, sidebarItemSubtitle, sidebarItemMeta, sidebarItemStatus, sidebarItemIndicator, sidebarItemMetaIcon, sidebarItemAside, sidebarItemCount, sidebarItemCountSeparator, sidebarItemThreadCount], RaftSidebarItemRecipe.slotNames);
  const RaftSidebarItemRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get sidebarItem => slotAt(0); RaftSlotStyle get sidebarItemIcon => slotAt(1); RaftSlotStyle get sidebarItemChannelIcon => slotAt(2); RaftSlotStyle get sidebarItemContent => slotAt(3); RaftSlotStyle get sidebarItemTitle => slotAt(4); RaftSlotStyle get sidebarItemSubtitle => slotAt(5); RaftSlotStyle get sidebarItemMeta => slotAt(6); RaftSlotStyle get sidebarItemStatus => slotAt(7); RaftSlotStyle get sidebarItemIndicator => slotAt(8); RaftSlotStyle get sidebarItemMetaIcon => slotAt(9); RaftSlotStyle get sidebarItemAside => slotAt(10); RaftSlotStyle get sidebarItemCount => slotAt(11); RaftSlotStyle get sidebarItemCountSeparator => slotAt(12); RaftSlotStyle get sidebarItemThreadCount => slotAt(13);
}
abstract final class RaftSidebarItemRecipe {
  static const String recipeName = 'sidebarItemRecipe';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftSidebarItemRecipeStyle resolve({bool? interactive, bool? wrap, bool? stacked, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftSidebarItemRecipeStyle._(_r.eval([interactive?.toString(), wrap?.toString(), stacked?.toString()], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(25);
}
