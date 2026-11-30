// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `drawerMotion`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftDrawerMotionRecipeSide {
  down('down'),
  up('up'),
  left('left'),
  right('right');

  const RaftDrawerMotionRecipeSide(this.css);
  final String css;
}

enum RaftDrawerMotionRecipeAxis {
  x('x'),
  y('y');

  const RaftDrawerMotionRecipeAxis(this.css);
  final String css;
}

class RaftDrawerMotionRecipeStyle extends RaftRecipeSlots {
  RaftDrawerMotionRecipeStyle({
    required RaftSlotStyle overlay,
    required RaftSlotStyle popup,
    required RaftSlotStyle content,
    required RaftSlotStyle swipeHandle,
  }) : super([
         overlay,
         popup,
         content,
         swipeHandle,
       ], RaftDrawerMotionRecipe.slotNames);
  const RaftDrawerMotionRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get overlay => slotAt(0);
  RaftSlotStyle get popup => slotAt(1);
  RaftSlotStyle get content => slotAt(2);
  RaftSlotStyle get swipeHandle => slotAt(3);
}

abstract final class RaftDrawerMotionRecipe {
  static const String recipeName = 'drawerMotion';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('side', ['down', 'up', 'left', 'right'], null, true),
    RaftRecipeAxis('axis', ['x', 'y'], null, true),
    RaftRecipeAxis('snapPoints', ['true', 'false'], null, true),
  ];
  static RaftDrawerMotionRecipeStyle resolve({
    RaftDrawerMotionRecipeSide? side,
    RaftDrawerMotionRecipeAxis? axis,
    bool? snapPoints,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftDrawerMotionRecipeStyle._(
    _r.eval([side?.css, axis?.css, snapPoints?.toString()], states, tokens),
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
    'lgUoBAdvdmVybGF5BXBvcHVwB2NvbnRlbnQLc3dpcGVIYW5kbGU3+gMEAwGAAJAEzQAAUo4D'
    '+wEFAgMBAj08AgIFIgECBQO9AQG7BFsEBaEDDwY4EwkxNSksJSEgHi8dAQIACREKCAsMDg0y'
    'MzAcNCorNh8mJSQiIB0nIy8GNSgsLy0uBTUogAUACrA0AQcf2gA1AQ8W2wAfAhAXINsAdQEU'
    'G4Cz2wAgAQ8W3gAi3QBmAgUVGtsAQ4Ag3QBmgCLdAGYCAxMY2wBDgCDdAGaAIt0AZgIEEhnb'
    'AEOAIN0AZoAiGRAXBAAEAAMBBQYHCAkKCwwNDg8QERIAAgAD',
  );
}
