// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `mobileNavServer`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftMobileNavServerRecipeStyle extends RaftRecipeSlots {
  RaftMobileNavServerRecipeStyle({
    required RaftSlotStyle item,
    required RaftSlotStyle content,
    required RaftSlotStyle scroll,
    required RaftSlotStyle list,
    required RaftSlotStyle group,
    required RaftSlotStyle row,
    required RaftSlotStyle rowLabel,
    required RaftSlotStyle rowBody,
    required RaftSlotStyle rowDescription,
    required RaftSlotStyle destinations,
    required RaftSlotStyle destination,
  }) : super([
         item,
         content,
         scroll,
         list,
         group,
         row,
         rowLabel,
         rowBody,
         rowDescription,
         destinations,
         destination,
       ], RaftMobileNavServerRecipe.slotNames);
  const RaftMobileNavServerRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get item => slotAt(0);
  RaftSlotStyle get content => slotAt(1);
  RaftSlotStyle get scroll => slotAt(2);
  RaftSlotStyle get list => slotAt(3);
  RaftSlotStyle get group => slotAt(4);
  RaftSlotStyle get row => slotAt(5);
  RaftSlotStyle get rowLabel => slotAt(6);
  RaftSlotStyle get rowBody => slotAt(7);
  RaftSlotStyle get rowDescription => slotAt(8);
  RaftSlotStyle get destinations => slotAt(9);
  RaftSlotStyle get destination => slotAt(10);
}

abstract final class RaftMobileNavServerRecipe {
  static const String recipeName = 'mobileNavServer';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftMobileNavServerRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftMobileNavServerRecipeStyle._(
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
    'qQIkCwRpdGVtB2NvbnRlbnQGc2Nyb2xsBGxpc3QFZ3JvdXADcm93CIADBUxhYmVsB4AIBEJv'
    'ZHkOgAcBRGWAKw1pcHRpb24MZGVzdGluYYgLAXMLyAAMfz5YAQEuAgK1AQEFIXACBgxvXEcf'
    'xAEsAewBfgEDCyYBAQEIAxYMmgJRBTWwAQsEA4MBDooBAw8NAxwWEFgKAQINAzsGJQcLBDIO'
    'AhUFFhg8KSUDFiYYBRYnFxgrBBYzGCscFj0zEjIjOCo6KB8xLS8dNBo2Ig8ZEAoLCAkBAAMp'
    'Jxc7BBYpFxgGKTsbORw3CCAzIREeKxQTHjAWKRIyGCMkKjoeMSwuHTWQNR4KDAsNBgcDBQQA'
    'AAABAAIAAwAEAAUABgAHAAgACQAK',
  );
}
