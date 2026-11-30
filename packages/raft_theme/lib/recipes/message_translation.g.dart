// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `messageTranslation`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftMessageTranslationRecipeStyle extends RaftRecipeSlots {
  RaftMessageTranslationRecipeStyle({
    required RaftSlotStyle translationOriginal,
    required RaftSlotStyle translationOriginalLabel,
    required RaftSlotStyle translationStatus,
    required RaftSlotStyle translationFailedStatus,
    required RaftSlotStyle translationProgressTrack,
    required RaftSlotStyle translationAction,
    required RaftSlotStyle translationRetryAction,
  }) : super([
         translationOriginal,
         translationOriginalLabel,
         translationStatus,
         translationFailedStatus,
         translationProgressTrack,
         translationAction,
         translationRetryAction,
       ], RaftMessageTranslationRecipe.slotNames);
  const RaftMessageTranslationRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get translationOriginal => slotAt(0);
  RaftSlotStyle get translationOriginalLabel => slotAt(1);
  RaftSlotStyle get translationStatus => slotAt(2);
  RaftSlotStyle get translationFailedStatus => slotAt(3);
  RaftSlotStyle get translationProgressTrack => slotAt(4);
  RaftSlotStyle get translationAction => slotAt(5);
  RaftSlotStyle get translationRetryAction => slotAt(6);
}

abstract final class RaftMessageTranslationRecipe {
  static const String recipeName = 'messageTranslation';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftMessageTranslationRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftMessageTranslationRecipeStyle._(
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
    '8gEVBxN0cmFuc2xhdGlvbk9yaWdpbmFsGNAAEwVMYWJlbBHIABgGU3RhdHVzF8gAEQVGYWls'
    'ZWSYF8kAQgxQcm9ncmVzc1RyYWNryQBCAUFjiAUAFsgAEQRSZXRyeZgWLBfcA94GZQ8CAQcB'
    'tQGaAS8Re54BOyvSAYMBCgIQETMGAg4NBAwDFBMICgsHDYAHAACgCB8VAAEIDQoLBhAEEQUS'
    'ARYJDwIAAAABAAIAAwAEAAUABQ==',
  );
}
