// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `formSection`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftFormSectionRecipeStyle extends RaftRecipeSlots {
  RaftFormSectionRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle head,
    required RaftSlotStyle titleRow,
    required RaftSlotStyle title,
    required RaftSlotStyle description,
  }) : super([
         root,
         head,
         titleRow,
         title,
         description,
       ], RaftFormSectionRecipe.slotNames);
  const RaftFormSectionRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get head => slotAt(1);
  RaftSlotStyle get titleRow => slotAt(2);
  RaftSlotStyle get title => slotAt(3);
  RaftSlotStyle get description => slotAt(4);
}

abstract final class RaftFormSectionRecipe {
  static const String recipeName = 'formSection';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftFormSectionRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftFormSectionRecipeStyle._(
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
    'aRQFBHJvb3QEaGVhZAh0aXRsZVJvdwWQCDILZGVzY3JpcHRpb24SgQUB8AUGAQMtBwQDA44D'
    'K9EBuQKoAQMDBQcDBQgOAgEABAMNBQmABBgLCgcMDQQHDwYRBAwHDxAAAAABAAIAAwAE',
  );
}
