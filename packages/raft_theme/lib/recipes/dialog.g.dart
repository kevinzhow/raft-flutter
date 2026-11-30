// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftDialogRecipeSize { sm('sm'), md('md'), lg('lg'), wide('wide'); const RaftDialogRecipeSize(this.css); final String css; }
enum RaftDialogRecipePlacement { center('center'), top('top'); const RaftDialogRecipePlacement(this.css); final String css; }
enum RaftDialogRecipeLayer { v0('0'), v1('1'); const RaftDialogRecipeLayer(this.css); final String css; }
class RaftDialogRecipeStyle extends RaftRecipeSlots {
  RaftDialogRecipeStyle({required RaftSlotStyle overlay, required RaftSlotStyle content, required RaftSlotStyle header, required RaftSlotStyle body, required RaftSlotStyle footer, required RaftSlotStyle footerNote, required RaftSlotStyle footerActions, required RaftSlotStyle title, required RaftSlotStyle description}) : super([overlay, content, header, body, footer, footerNote, footerActions, title, description], RaftDialogRecipe.slotNames);
  const RaftDialogRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get overlay => slotAt(0); RaftSlotStyle get content => slotAt(1); RaftSlotStyle get header => slotAt(2); RaftSlotStyle get body => slotAt(3); RaftSlotStyle get footer => slotAt(4); RaftSlotStyle get footerNote => slotAt(5); RaftSlotStyle get footerActions => slotAt(6); RaftSlotStyle get title => slotAt(7); RaftSlotStyle get description => slotAt(8);
}
abstract final class RaftDialogRecipe {
  static const String recipeName = 'dialog';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftDialogRecipeStyle resolve({RaftDialogRecipeSize? size, RaftDialogRecipePlacement? placement, bool? keyboard, bool? bar, RaftDialogRecipeLayer? layer, bool? nested, bool? start, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftDialogRecipeStyle._(_r.eval([size?.css, placement?.css, keyboard?.toString(), bar?.toString(), layer?.css, nested?.toString(), start?.toString()], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(8);
}
