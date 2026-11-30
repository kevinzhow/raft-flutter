// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `webAgentResetOptions`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftWebAgentResetOptionsRecipeStyle extends RaftRecipeSlots {
  RaftWebAgentResetOptionsRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle row,
    required RaftSlotStyle indicator,
    required RaftSlotStyle content,
    required RaftSlotStyle title,
    required RaftSlotStyle description,
  }) : super([
         root,
         row,
         indicator,
         content,
         title,
         description,
       ], RaftWebAgentResetOptionsRecipe.slotNames);
  const RaftWebAgentResetOptionsRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get row => slotAt(1);
  RaftSlotStyle get indicator => slotAt(2);
  RaftSlotStyle get content => slotAt(3);
  RaftSlotStyle get title => slotAt(4);
  RaftSlotStyle get description => slotAt(5);
}

abstract final class RaftWebAgentResetOptionsRecipe {
  static const String recipeName = 'webAgentResetOptions';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftWebAgentResetOptionsRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftWebAgentResetOptionsRecipeStyle._(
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
    'Z2YGBHJvb3QDcm93CWluZGljYXRvcgdjb250ZW50BXRpdGxlC2Rlc2NyaXB0aW9uEPgKBDMC'
    'BQEFjgPqARCvAlBiAQUTBgEEBQAIBwYKAQsEAAkBBQMPAw0DDAIOAAAAAQACAAMABAAF',
  );
}
