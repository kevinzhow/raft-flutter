// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `webSelectionRow`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftWebSelectionRowRecipeStyle extends RaftRecipeSlots {
  RaftWebSelectionRowRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle leading,
    required RaftSlotStyle label,
    required RaftSlotStyle indicator,
  }) : super([
         root,
         leading,
         label,
         indicator,
       ], RaftWebSelectionRowRecipe.slotNames);
  const RaftWebSelectionRowRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get leading => slotAt(1);
  RaftSlotStyle get label => slotAt(2);
  RaftSlotStyle get indicator => slotAt(3);
}

abstract final class RaftWebSelectionRowRecipe {
  static const String recipeName = 'webSelectionRow';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('checked', ['true', 'false'], 'false', false),
    RaftRecipeAxis('disabled', ['true', 'false'], 'false', false),
    RaftRecipeAxis('italic', ['true', 'false'], 'false', false),
  ];
  static RaftWebSelectionRowRecipeStyle resolve({
    bool? checked,
    bool? disabled,
    bool? italic,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftWebSelectionRowRecipeStyle._(
    _r.eval(
      [checked?.toString(), disabled?.toString(), italic?.toString()],
      states,
      tokens,
    ),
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
    'jAFeBARyb290B2xlYWRpbmcFbGFiZWwJaW5kaWNhdG9yGuQHlAMPIgQNqgGTAVEEAfoCBZYB'
    'OyYUBj4LAQQKRCwEBw4BBhgICQUMDg0WEgsAFAUBEA8ICgIZFQMPExEBFxDJAB0DEwcCA80A'
    'EAwEAwAFAAYAAQQCBAAD',
  );
}
