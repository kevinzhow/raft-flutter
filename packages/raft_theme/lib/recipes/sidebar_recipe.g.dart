// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `sidebarRecipe`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftSidebarRecipeStyle extends RaftRecipeSlots {
  RaftSidebarRecipeStyle({
    required RaftSlotStyle sidebarRoot,
    required RaftSlotStyle sidebarHeader,
    required RaftSlotStyle sidebarHeaderMask,
    required RaftSlotStyle sidebarHeaderMaskLayer,
    required RaftSlotStyle sidebarHeaderTitle,
    required RaftSlotStyle sidebarGroupLabel,
    required RaftSlotStyle sidebarBody,
    required RaftSlotStyle sidebarContent,
    required RaftSlotStyle sidebarViewport,
    required RaftSlotStyle sidebarContentInner,
  }) : super([
         sidebarRoot,
         sidebarHeader,
         sidebarHeaderMask,
         sidebarHeaderMaskLayer,
         sidebarHeaderTitle,
         sidebarGroupLabel,
         sidebarBody,
         sidebarContent,
         sidebarViewport,
         sidebarContentInner,
       ], RaftSidebarRecipe.slotNames);
  const RaftSidebarRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get sidebarRoot => slotAt(0);
  RaftSlotStyle get sidebarHeader => slotAt(1);
  RaftSlotStyle get sidebarHeaderMask => slotAt(2);
  RaftSlotStyle get sidebarHeaderMaskLayer => slotAt(3);
  RaftSlotStyle get sidebarHeaderTitle => slotAt(4);
  RaftSlotStyle get sidebarGroupLabel => slotAt(5);
  RaftSlotStyle get sidebarBody => slotAt(6);
  RaftSlotStyle get sidebarContent => slotAt(7);
  RaftSlotStyle get sidebarViewport => slotAt(8);
  RaftSlotStyle get sidebarContentInner => slotAt(9);
}

abstract final class RaftSidebarRecipe {
  static const String recipeName = 'sidebarRecipe';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftSidebarRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) =>
      RaftSidebarRecipeStyle._(_r.eval(const [], states, tokens), slotNames);
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = RaftCompiledRecipe(
    raftRecipeEngine,
    recipeName,
    axes,
    'zgINCgtzaWRlYmFyUm9vdA2gCwZIZWFkZXIRygANBE1hc2sWzgARBUxheWVyEsoAFgRUaXRs'
    'Zag7CUdyb3VwTGFiZWyoZwRCb2R5DqALB0NvbnRlbnQPoA4IVmlld3BvcnQTywAeZklubmVy'
    'NIkCAvEBZVLhARoMvgMBAy0HCq0BiQFSBkMBETAVMQIdDgQxVwMBDgJKIwMKDBsyECc7AQIJ'
    'Hw4bLAwKDScIKhkoCgIWBSwSBxUPCBEOKQ0GByUFLBMUAAEDBiIEEC8zDwOABRsGMQsMLiwU'
    'CyYkIRgXDCsLHDAtBycIGQkdBRIFgAchGwkFKhkJHh8FGhsyIyAAAAABAAIAAwAEAAUABgAH'
    'AAgACQ==',
  );
}
