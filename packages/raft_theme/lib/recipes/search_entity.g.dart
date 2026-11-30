// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `searchEntity`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftSearchEntityRecipeStyle extends RaftRecipeSlots {
  RaftSearchEntityRecipeStyle({
    required RaftSlotStyle entity,
    required RaftSlotStyle entityLeading,
    required RaftSlotStyle entityIcon,
    required RaftSlotStyle entityActivity,
    required RaftSlotStyle entityContent,
    required RaftSlotStyle entityHeader,
    required RaftSlotStyle entityTitle,
    required RaftSlotStyle entityDescription,
  }) : super([
         entity,
         entityLeading,
         entityIcon,
         entityActivity,
         entityContent,
         entityHeader,
         entityTitle,
         entityDescription,
       ], RaftSearchEntityRecipe.slotNames);
  const RaftSearchEntityRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get entity => slotAt(0);
  RaftSlotStyle get entityLeading => slotAt(1);
  RaftSlotStyle get entityIcon => slotAt(2);
  RaftSlotStyle get entityActivity => slotAt(3);
  RaftSlotStyle get entityContent => slotAt(4);
  RaftSlotStyle get entityHeader => slotAt(5);
  RaftSlotStyle get entityTitle => slotAt(6);
  RaftSlotStyle get entityDescription => slotAt(7);
}

abstract final class RaftSearchEntityRecipe {
  static const String recipeName = 'searchEntity';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftSearchEntityRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftSearchEntityRecipeStyle._(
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
    'rwIICAZlbnRpdHkNmAYHTGVhZGluZwqYDQRJY29uDpgKBEFjdGl2uCcDQ29udIAJAAyYDQBI'
    'gDUCZXILmAwFVGl0bGURmAtBRGVzY3JpcHRpb25N3QMZAQEBugEDdAoBBwIBCQEIAQMMBxcc'
    'CgQDAREMXsQBXDABAw4BJQEGAwL6AhACBSNxOCtAgDJ/QAU4HAYYNQ4JDwQHGwICHQQ1AgsF'
    'CkQsCDAfMEwrKEpAGDtILzg5LTwqFkI1AgMELgE6Nw8HEwgKDRAOEQkSCww0MwYxMh4cIiMD'
    'PB9DCR8rLDZEPxRJAAsFKUM9G0U+GRoVQQUwIB8hJgQfMCsnBkskRiVIHQUXS0dJHQAAAAEL'
    'AAIAAwAEAAUABgAH',
  );
}
