// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `radioGroup`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftRadioGroupRecipeStyle extends RaftRecipeSlots {
  RaftRadioGroupRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle item,
    required RaftSlotStyle indicator,
    required RaftSlotStyle dot,
  }) : super([root, item, indicator, dot], RaftRadioGroupRecipe.slotNames);
  const RaftRadioGroupRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get item => slotAt(1);
  RaftSlotStyle get indicator => slotAt(2);
  RaftSlotStyle get dot => slotAt(3);
}

abstract final class RaftRadioGroupRecipe {
  static const String recipeName = 'radioGroup';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftRadioGroupRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftRadioGroupRecipeStyle._(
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
    'f34EBHJvb3QEaXRlbQlpbmRpY2F0b3IDZG90J7kC8QIBHgIIBqIBFBoEDtsBAQECAgEG1QEn'
    'EQoX5gIRBfoCSxhXISEOBhM8NEsECBcmFgwNDhUAGR4YICUZGh8bEQUDBAYcAgEiCgsIJBQQ'
    'DxIFHRMjGRoECR8HIQAAAAEAAgAD',
  );
}
