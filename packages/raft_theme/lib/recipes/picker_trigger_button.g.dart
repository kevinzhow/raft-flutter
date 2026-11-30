// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `pickerTriggerButton`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftPickerTriggerButtonRecipeStyle extends RaftRecipeSlots {
  RaftPickerTriggerButtonRecipeStyle({required RaftSlotStyle base})
    : super([base], RaftPickerTriggerButtonRecipe.slotNames);
  const RaftPickerTriggerButtonRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get base => slotAt(0);
}

abstract final class RaftPickerTriggerButtonRecipe {
  static const String recipeName = 'pickerTriggerButton';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftPickerTriggerButtonRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftPickerTriggerButtonRecipeStyle._(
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
    'jwEdAQRiYXNlPkoGAa0CAQFLCAUC3wERCQ/DAQfpATkBiABsFgFUBQgBBAMBAUUFEQEIxAFE'
    'AjY+BAQJBaABDcsBAwKYAQoVHhQQXAxINgE+NiomMDktLgwNCy89ODEyMzwgIR0fKCcICQAl'
    'Nw8ONDUjOiQ7KywpChIWFRMUERcYIhoeHBsGBwIBGRADBAUAAA==',
  );
}
