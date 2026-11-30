// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `webMemberPicker`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftWebMemberPickerRecipeStyle extends RaftRecipeSlots {
  RaftWebMemberPickerRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle group,
    required RaftSlotStyle row,
    required RaftSlotStyle label,
    required RaftSlotStyle empty,
    required RaftSlotStyle badge,
    required RaftSlotStyle scroller,
    required RaftSlotStyle rows,
  }) : super([
         root,
         group,
         row,
         label,
         empty,
         badge,
         scroller,
         rows,
       ], RaftWebMemberPickerRecipe.slotNames);
  const RaftWebMemberPickerRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get group => slotAt(1);
  RaftSlotStyle get row => slotAt(2);
  RaftSlotStyle get label => slotAt(3);
  RaftSlotStyle get empty => slotAt(4);
  RaftSlotStyle get badge => slotAt(5);
  RaftSlotStyle get scroller => slotAt(6);
  RaftSlotStyle get rows => slotAt(7);
}

abstract final class RaftWebMemberPickerRecipe {
  static const String recipeName = 'webMemberPicker';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('fill', ['false', 'true'], 'false', false),
  ];
  static RaftWebMemberPickerRecipeStyle resolve({
    bool? fill,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftWebMemberPickerRecipeStyle._(
    _r.eval([fill?.toString()], states, tokens),
    slotNames,
  );
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = RaftCompiledRecipe(
    raftRecipeEngine,
    recipeName,
    axes,
    'xAEqCARyb290BWdyb3VwA3JvdwVsYWJlbAVlbXB0eQViYWRnZQhzY3JvbGxlcoApdHdzLI8H'
    'HA4exgHbAQEDLQcBCAIJCQQGxQIsAjK2AQ8DRAJCCQ09CCYVDw0fAX0BCgINCTsKCAUXBxok'
    'AQIACAMgHxwJJggoEQMFFxMMIyAWIh0eKQkqGRgEBQonERcrBSAhCSUoBAUXEgsEFRcbFAQP'
    'EA0OCqg+ARUGiBQSBgEACAABAAIAAwAEAAUBBgkABw==',
  );
}
