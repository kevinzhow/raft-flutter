// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `ellipsis`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftEllipsisRecipeStyle extends RaftRecipeSlots {
  RaftEllipsisRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle text,
    required RaftSlotStyle content,
    required RaftSlotStyle spacer,
    required RaftSlotStyle after,
  }) : super([
         root,
         text,
         content,
         spacer,
         after,
       ], RaftEllipsisRecipe.slotNames);
  const RaftEllipsisRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get text => slotAt(1);
  RaftSlotStyle get content => slotAt(2);
  RaftSlotStyle get spacer => slotAt(3);
  RaftSlotStyle get after => slotAt(4);
}

abstract final class RaftEllipsisRecipe {
  static const String recipeName = 'ellipsis';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('multiline', ['true', 'false'], null, true),
    RaftRecipeAxis('expanded', ['true', 'false'], null, true),
    RaftRecipeAxis('clickable', ['true', 'false'], null, true),
  ];
  static RaftEllipsisRecipeStyle resolve({
    bool? multiline,
    bool? expanded,
    bool? clickable,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftEllipsisRecipeStyle._(
    _r.eval(
      [multiline?.toString(), expanded?.toString(), clickable?.toString()],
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
    'twE5BQRyb290BHRleHQHY29udGVudAZzcGFjZXIFYWZ0ZXIb+AXbARLvAaQBAQlDWCZCsgEQ'
    'JARNiAH9AYAAIn+2AQwjBQEOBwkQDwsMBwAEEBYSEwAFBgoXAwgDAwgVBRACgBAGAxAZGAQQ'
    'AoAEgCYNBAUQBRoNEQUDCAYBFAaACwMCDREEgAYADogXDAIOAQAIAAcBBQEGBwaABQUJCwkM'
    'DQyABbARBwACAAMBBAoE',
  );
}
