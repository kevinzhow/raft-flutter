// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
class RaftMessageForwardedBundleRecipeStyle extends RaftRecipeSlots {
  RaftMessageForwardedBundleRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle header, required RaftSlotStyle headerContent, required RaftSlotStyle headerLabel, required RaftSlotStyle headerCount, required RaftSlotStyle source, required RaftSlotStyle sourceLabel, required RaftSlotStyle items, required RaftSlotStyle footerAction}) : super([root, header, headerContent, headerLabel, headerCount, source, sourceLabel, items, footerAction], RaftMessageForwardedBundleRecipe.slotNames);
  const RaftMessageForwardedBundleRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get header => slotAt(1); RaftSlotStyle get headerContent => slotAt(2); RaftSlotStyle get headerLabel => slotAt(3); RaftSlotStyle get headerCount => slotAt(4); RaftSlotStyle get source => slotAt(5); RaftSlotStyle get sourceLabel => slotAt(6); RaftSlotStyle get items => slotAt(7); RaftSlotStyle get footerAction => slotAt(8);
}
abstract final class RaftMessageForwardedBundleRecipe {
  static const String recipeName = 'messageForwardedBundle';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftMessageForwardedBundleRecipeStyle resolve({bool? fullWidth, bool? collapsed, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftMessageForwardedBundleRecipeStyle._(_r.eval([fullWidth?.toString(), collapsed?.toString()], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(76);
}
