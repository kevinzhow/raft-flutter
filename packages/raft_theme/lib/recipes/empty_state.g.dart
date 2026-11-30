// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `emptyState`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftEmptyStateRecipeStyle extends RaftRecipeSlots {
  RaftEmptyStateRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle content,
    required RaftSlotStyle icon,
    required RaftSlotStyle title,
    required RaftSlotStyle description,
    required RaftSlotStyle actions,
  }) : super([
         root,
         content,
         icon,
         title,
         description,
         actions,
       ], RaftEmptyStateRecipe.slotNames);
  const RaftEmptyStateRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get content => slotAt(1);
  RaftSlotStyle get icon => slotAt(2);
  RaftSlotStyle get title => slotAt(3);
  RaftSlotStyle get description => slotAt(4);
  RaftSlotStyle get actions => slotAt(5);
}

abstract final class RaftEmptyStateRecipe {
  static const String recipeName = 'emptyState';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftEmptyStateRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftEmptyStateRecipeStyle._(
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
    'nAEPBgRyb290B2NvbnRlbnQEaYAIFAV0aXRsZQtkZXNjcmlwdGlvbgdhY4gGBnMkpgIBCwGA'
    'AC2kAQmVBwQtBwr9AhEFYA8EBQJNMCIG+wEJpwEEAwoDBghsBgoJIxcKDxAaFhsegAoAE4AL'
    'MA0eAAEHFQ4PEAcfCAkUIxIeHAwhCyAMGSMeIgMCBgQFER0fARgAAAABAAIAAwAEAAU=',
  );
}
