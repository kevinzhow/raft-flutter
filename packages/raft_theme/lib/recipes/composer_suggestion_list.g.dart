// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// ignore_for_file: type=lint
// dart format off
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';
enum RaftComposerSuggestionListRecipeIconVariant { avatar('avatar'), framed('framed'), auxiliary('auxiliary'), inline('inline'); const RaftComposerSuggestionListRecipeIconVariant(this.css); final String css; }
enum RaftComposerSuggestionListRecipeMetaVariant { text('text'), code('code'); const RaftComposerSuggestionListRecipeMetaVariant(this.css); final String css; }
class RaftComposerSuggestionListRecipeStyle extends RaftRecipeSlots {
  RaftComposerSuggestionListRecipeStyle({required RaftSlotStyle root, required RaftSlotStyle group, required RaftSlotStyle groupLabel, required RaftSlotStyle item, required RaftSlotStyle content, required RaftSlotStyle icon, required RaftSlotStyle title, required RaftSlotStyle aside, required RaftSlotStyle meta}) : super([root, group, groupLabel, item, content, icon, title, aside, meta], RaftComposerSuggestionListRecipe.slotNames);
  const RaftComposerSuggestionListRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0); RaftSlotStyle get group => slotAt(1); RaftSlotStyle get groupLabel => slotAt(2); RaftSlotStyle get item => slotAt(3); RaftSlotStyle get content => slotAt(4); RaftSlotStyle get icon => slotAt(5); RaftSlotStyle get title => slotAt(6); RaftSlotStyle get aside => slotAt(7); RaftSlotStyle get meta => slotAt(8);
}
abstract final class RaftComposerSuggestionListRecipe {
  static const String recipeName = 'composerSuggestionList';
  static List<String> get slotNames => _r.slotNames;
  static List<RaftRecipeAxis> get axes => _r.axes;
  static RaftComposerSuggestionListRecipeStyle resolve({bool? separated, RaftComposerSuggestionListRecipeIconVariant? iconVariant, RaftComposerSuggestionListRecipeMetaVariant? metaVariant, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => RaftComposerSuggestionListRecipeStyle._(_r.eval([separated?.toString(), iconVariant?.css, metaVariant?.css], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = raftCompiledRecipe(95);
}
