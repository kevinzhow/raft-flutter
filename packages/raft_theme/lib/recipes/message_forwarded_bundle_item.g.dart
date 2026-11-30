// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftMessageForwardedBundleItemRecipeAction { static_('static'), interactive('interactive'); const RaftMessageForwardedBundleItemRecipeAction(this.css); final String css; }
class RaftMessageForwardedBundleItemRecipeStyle extends RaftRecipeSlots {
  RaftMessageForwardedBundleItemRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle meta, required RaftSlotStyle author, required RaftSlotStyle itemContent, required RaftSlotStyle attachments, required RaftSlotStyle attachment, required RaftSlotStyle attachmentName, required RaftSlotStyle attachmentMeta}) : super([root, meta, author, itemContent, attachments, attachment, attachmentName, attachmentMeta], RaftMessageForwardedBundleItemRecipe.slotNames);
  const RaftMessageForwardedBundleItemRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get meta => slotAt(1); RaftSlotStyle get author => slotAt(2); RaftSlotStyle get itemContent => slotAt(3); RaftSlotStyle get attachments => slotAt(4); RaftSlotStyle get attachment => slotAt(5); RaftSlotStyle get attachmentName => slotAt(6); RaftSlotStyle get attachmentMeta => slotAt(7);
}
abstract final class RaftMessageForwardedBundleItemRecipe {
  static const String recipeName = 'messageForwardedBundleItem';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftMessageForwardedBundleItemRecipeStyle resolve({RaftMessageForwardedBundleItemRecipeAction? action, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftMessageForwardedBundleItemRecipeStyle._(_r.eval([action?.css], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(77);
}
