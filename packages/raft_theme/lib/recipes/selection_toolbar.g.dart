// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `selectionToolbar`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftSelectionToolbarRecipeStyle extends RaftRecipeSlots {
  RaftSelectionToolbarRecipeStyle({
    required RaftSlotStyle dock,
    required RaftSlotStyle root,
    required RaftSlotStyle count,
    required RaftSlotStyle countValue,
    required RaftSlotStyle hint,
    required RaftSlotStyle actions,
    required RaftSlotStyle action,
    required RaftSlotStyle actionLabel,
    required RaftSlotStyle actionChevron,
    required RaftSlotStyle more,
    required RaftSlotStyle close,
  }) : super([
         dock,
         root,
         count,
         countValue,
         hint,
         actions,
         action,
         actionLabel,
         actionChevron,
         more,
         close,
       ], RaftSelectionToolbarRecipe.slotNames);
  const RaftSelectionToolbarRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get dock => slotAt(0);
  RaftSlotStyle get root => slotAt(1);
  RaftSlotStyle get count => slotAt(2);
  RaftSlotStyle get countValue => slotAt(3);
  RaftSlotStyle get hint => slotAt(4);
  RaftSlotStyle get actions => slotAt(5);
  RaftSlotStyle get action => slotAt(6);
  RaftSlotStyle get actionLabel => slotAt(7);
  RaftSlotStyle get actionChevron => slotAt(8);
  RaftSlotStyle get more => slotAt(9);
  RaftSlotStyle get close => slotAt(10);
}

abstract final class RaftSelectionToolbarRecipe {
  static const String recipeName = 'selectionToolbar';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('menu', ['true', 'false'], null, true),
  ];
  static RaftSelectionToolbarRecipeStyle resolve({
    bool? menu,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftSelectionToolbarRecipeStyle._(
    _r.eval([menu?.toString()], states, tokens),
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
    'nAIRCwRkb2NrBHJvb3QFY291bnQKkAUSVmFsdWUEaGludAdhY3Rpb25zBpgHAAuYBgVMYWJl'
    'bA2YC39DaGV2cm9uBG1vcmUFY2xvc2U+CVMDQgufAugBMa8BMvoBAgaxATEFCK0BjQFSC4sB'
    'GAEBBAYBCgYBAQcHBwPBARIwBwIoAgkGIQQECSIDAg4YER8BCgJ8BQ8MCiYGEwk9DRQrJAMP'
    'OxAZESksMAgtLjEAFQECCTInJSA8Nw45NigBDwYyKDw4OgoCEBkNBTMUKgcvISMfHRgXCwM1'
    'HBsFBBI0FhoJEgwFM4gYAiIEM4AFsCaIJRgeAAAAAQACAAMABAAFAQYLBgAHAAgACQAK',
  );
}
