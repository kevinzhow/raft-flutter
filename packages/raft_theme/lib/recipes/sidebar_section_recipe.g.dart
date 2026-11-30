// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `sidebarSectionRecipe`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftSidebarSectionRecipeStyle extends RaftRecipeSlots {
  RaftSidebarSectionRecipeStyle({
    required RaftSlotStyle sidebarSection,
    required RaftSlotStyle sidebarList,
    required RaftSlotStyle sidebarSectionEmpty,
    required RaftSlotStyle sidebarSectionHeader,
    required RaftSlotStyle sidebarSectionDisclosure,
    required RaftSlotStyle sidebarSectionChevronSlot,
    required RaftSlotStyle sidebarSectionEndChevron,
    required RaftSlotStyle sidebarSectionTitle,
    required RaftSlotStyle sidebarSectionCount,
    required RaftSlotStyle sidebarSectionAttention,
    required RaftSlotStyle sidebarSectionTrailing,
    required RaftSlotStyle sidebarSectionControls,
    required RaftSlotStyle sidebarSectionControl,
  }) : super([
         sidebarSection,
         sidebarList,
         sidebarSectionEmpty,
         sidebarSectionHeader,
         sidebarSectionDisclosure,
         sidebarSectionChevronSlot,
         sidebarSectionEndChevron,
         sidebarSectionTitle,
         sidebarSectionCount,
         sidebarSectionAttention,
         sidebarSectionTrailing,
         sidebarSectionControls,
         sidebarSectionControl,
       ], RaftSidebarSectionRecipe.slotNames);
  const RaftSidebarSectionRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get sidebarSection => slotAt(0);
  RaftSlotStyle get sidebarList => slotAt(1);
  RaftSlotStyle get sidebarSectionEmpty => slotAt(2);
  RaftSlotStyle get sidebarSectionHeader => slotAt(3);
  RaftSlotStyle get sidebarSectionDisclosure => slotAt(4);
  RaftSlotStyle get sidebarSectionChevronSlot => slotAt(5);
  RaftSlotStyle get sidebarSectionEndChevron => slotAt(6);
  RaftSlotStyle get sidebarSectionTitle => slotAt(7);
  RaftSlotStyle get sidebarSectionCount => slotAt(8);
  RaftSlotStyle get sidebarSectionAttention => slotAt(9);
  RaftSlotStyle get sidebarSectionTrailing => slotAt(10);
  RaftSlotStyle get sidebarSectionControls => slotAt(11);
  RaftSlotStyle get sidebarSectionControl => slotAt(12);
}

abstract final class RaftSidebarSectionRecipe {
  static const String recipeName = 'sidebarSectionRecipe';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftSidebarSectionRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftSidebarSectionRecipeStyle._(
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
    'iAQQDQ5zaWRlYmFyU2VjdGlvbgugDgRMaXN0E8sAGgVFbXB0eRTLABMGSGVhZGVyGMsAFApE'
    'aXNjbG9zdXJlGcsAGApDaGV2cm9uU2xvdMwAMgJFbmSgHMwAdARUaXRsZcwAEwVDb3VudBfL'
    'ABMEQXR0ZW6ICAAWzAA/BnJhaWxpbmfMABYIQ29udHJvbHMV0gAWPVVDAQFtWWxUDxMwoAHv'
    'AckCCAd0AQMjAggFAQEHAQEBZjMBJg9nFjERBAEBpwEEAggCBgEEAQIOIwQEIQgpgCBnAQEk'
    'DQwfLAEBEBMMARQQJhwTJikDECYbKg0CHUgFDxEYSTAGRy5JF09QEA8kJR42IBtGQEFFKzEt'
    'Lz0UDzMQJAIFIBpLCxdPFDdSUD4SAAEGD01MJCYqBCEoCAwCM1MFFVEWTlAGIzSAFAMcBkoP'
    'gAcMJwUPTCQZBB5KDx9UNYAWLz8DMiksBwYJUCIKEw0OODo5QkRDOzwAAAABAAIAAwAEAAUA'
    'BgAHAAgACQAKAAsADA==',
  );
}
