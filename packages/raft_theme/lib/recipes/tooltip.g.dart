// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `tooltip`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftTooltipRecipeStyle extends RaftRecipeSlots {
  RaftTooltipRecipeStyle({
    required RaftSlotStyle trigger,
    required RaftSlotStyle positioner,
    required RaftSlotStyle content,
    required RaftSlotStyle body,
    required RaftSlotStyle bodyIcon,
    required RaftSlotStyle bodyText,
    required RaftSlotStyle arrow,
  }) : super([
         trigger,
         positioner,
         content,
         body,
         bodyIcon,
         bodyText,
         arrow,
       ], RaftTooltipRecipe.slotNames);
  const RaftTooltipRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get trigger => slotAt(0);
  RaftSlotStyle get positioner => slotAt(1);
  RaftSlotStyle get content => slotAt(2);
  RaftSlotStyle get body => slotAt(3);
  RaftSlotStyle get bodyIcon => slotAt(4);
  RaftSlotStyle get bodyText => slotAt(5);
  RaftSlotStyle get arrow => slotAt(6);
}

abstract final class RaftTooltipRecipe {
  static const String recipeName = 'tooltip';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('hasLeadingIcon', ['true', 'false'], null, true),
  ];
  static RaftTooltipRecipeStyle resolve({
    bool? hasLeadingIcon,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftTooltipRecipeStyle._(
    _r.eval([hasLeadingIcon?.toString()], states, tokens),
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
    '8AEhBwd0cmlnZ2VyCnBvc2l0aW9uZXIHY29udGVudARib2R5CIgEAEmAEZAIDFRleHQFYXJy'
    'b3dBJAGoAAyiAg0DMgGABBeOAQECiAIAAoAFc2oCL00BKAkZATQDFo8CAWAQAnCMARZlCAZd'
    'OAwTHBYNA2IIQDsGDAgBOAQrQDMxGjM2Ki0uNDUwMT0hIiAfHRweLzcPPCYlOSkoERAuOz4/'
    'BwkEAA0CAwUGDggBBDoKDAsCLiQOMyMyGxIRGBcZGhYVExQTzQAnEiMsJwAAAAEAAgEDBwMA'
    'BAAFAAY=',
  );
}
