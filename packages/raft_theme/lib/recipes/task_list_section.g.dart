// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `taskListSection`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftTaskListSectionRecipeStyle extends RaftRecipeSlots {
  RaftTaskListSectionRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle trigger,
    required RaftSlotStyle heading,
    required RaftSlotStyle badge,
    required RaftSlotStyle count,
    required RaftSlotStyle chevron,
    required RaftSlotStyle panel,
    required RaftSlotStyle items,
    required RaftSlotStyle empty,
  }) : super([
         root,
         trigger,
         heading,
         badge,
         count,
         chevron,
         panel,
         items,
         empty,
       ], RaftTaskListSectionRecipe.slotNames);
  const RaftTaskListSectionRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get trigger => slotAt(1);
  RaftSlotStyle get heading => slotAt(2);
  RaftSlotStyle get badge => slotAt(3);
  RaftSlotStyle get count => slotAt(4);
  RaftSlotStyle get chevron => slotAt(5);
  RaftSlotStyle get panel => slotAt(6);
  RaftSlotStyle get items => slotAt(7);
  RaftSlotStyle get empty => slotAt(8);
}

abstract final class RaftTaskListSectionRecipe {
  static const String recipeName = 'taskListSection';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftTaskListSectionRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftTaskListSectionRecipeStyle._(
    _r.eval(const [], states, tokens),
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
    'ygF/CQRyb290B3RyaWdnZXIHaGVhZGluZwViYWRnZQVjb3VudAdjaGV2cm9uBXBhbmVsBWl0'
    'ZW1zBWVtcHR5LLUBBqEBgQHOAwYJ9AGaATAnCgUBAQolRBOBAhEFBLMBMgUJFm0NjwEQKwEk'
    'LC8HAw0DIhwvCAEjEhAJKykUJxwIGRcRFg8hDiULJgoECRoUDwkTFA8diA4vAgQMKA0mCxMi'
    'ARQqAxEbACYSAQcNHgkYFBUfIAQFBiQlJgAAAAEAAgADAAQABQAGgA0ABw==',
  );
}
