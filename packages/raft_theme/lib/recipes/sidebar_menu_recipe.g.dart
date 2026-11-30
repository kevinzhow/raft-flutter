// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `sidebarMenuRecipe`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftSidebarMenuRecipeStyle extends RaftRecipeSlots {
  RaftSidebarMenuRecipeStyle({
    required RaftSlotStyle sidebarMenu,
    required RaftSlotStyle sidebarMenuIcon,
    required RaftSlotStyle sidebarMenuTitle,
    required RaftSlotStyle sidebarMenuAside,
    required RaftSlotStyle sidebarMenuCount,
  }) : super([
         sidebarMenu,
         sidebarMenuIcon,
         sidebarMenuTitle,
         sidebarMenuAside,
         sidebarMenuCount,
       ], RaftSidebarMenuRecipe.slotNames);
  const RaftSidebarMenuRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get sidebarMenu => slotAt(0);
  RaftSlotStyle get sidebarMenuIcon => slotAt(1);
  RaftSlotStyle get sidebarMenuTitle => slotAt(2);
  RaftSlotStyle get sidebarMenuAside => slotAt(3);
  RaftSlotStyle get sidebarMenuCount => slotAt(4);
}

abstract final class RaftSidebarMenuRecipe {
  static const String recipeName = 'sidebarMenuRecipe';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftSidebarMenuRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftSidebarMenuRecipeStyle._(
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
    'rgENBQtzaWRlYmFyTWVudQ/IAAsESWNvbhDIAA8EVGl0bGXJABAAQYgLyQAQTkNvdW50INYD'
    'BAMNBQGNAvsEASYKBQEBCAHQAX1CBfcBMVLgARwRKCkDECYbBREHFAgSEA8XDRsKFR4cEQYW'
    'CQsHGBITAQAEGQIDBQIUHwSADhAOBQsdDBocAAAAAQACAAMABA==',
  );
}
