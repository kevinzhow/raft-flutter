// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `badge`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftBadgeRecipeAppearance {
  solid('solid'),
  soft('soft'),
  outline('outline');

  const RaftBadgeRecipeAppearance(this.css);
  final String css;
}

enum RaftBadgeRecipeVariant {
  default_('default'),
  primary('primary'),
  you('you'),
  busy('busy'),
  information('information'),
  muted('muted'),
  accent('accent'),
  success('success'),
  warning('warning'),
  danger('danger');

  const RaftBadgeRecipeVariant(this.css);
  final String css;
}

class RaftBadgeRecipeStyle extends RaftRecipeSlots {
  RaftBadgeRecipeStyle({required RaftSlotStyle root})
    : super([root], RaftBadgeRecipe.slotNames);
  const RaftBadgeRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
}

abstract final class RaftBadgeRecipe {
  static const String recipeName = 'badge';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('appearance', ['solid', 'soft', 'outline'], 'solid', false),
    RaftRecipeAxis(
      'variant',
      [
        'default',
        'primary',
        'you',
        'busy',
        'information',
        'muted',
        'accent',
        'success',
        'warning',
        'danger',
      ],
      'default',
      false,
    ),
  ];
  static RaftBadgeRecipeStyle resolve({
    RaftBadgeRecipeAppearance? appearance,
    RaftBadgeRecipeVariant? variant,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftBadgeRecipeStyle._(
    _r.eval([appearance?.css, variant?.css], states, tokens),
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
    'xQobAQRyb290WYkB/wEBUQMKjQMCAgEDAQIJAQEBDoAIAQEGgAgImwMGAgEHAg4BiBABPwWA'
    'ERoHwAEKtQEEAgECCAVvPCYmBypXlAEuBAsKHDGAHYAAIAIaBAIGBAUHBgUDCRUNOQUbLi5X'
    'NUEzKztYPClMOlVWH4BjGwAbGh4dHEJDRUZESEcsOTRAJklSMDI9PgUlIhPrAC4ACOsALgAZ'
    '6wAuABHrAC4AD+sALgANuC7fACwCBidR6wBdABTrAC4AF+sALgUKKi4tVziYMAA/gDEAKogy'
    'AATNADMFNjdOJCEM5wAqAQkp5gAq5wBUABLnACoAEOcAKgAO5wAqAAfnACoAFecAKgAY5wAq'
    'AQssyQAq1AAnCCdRKBZPLzEjIOUALIgrAEvpACwAUOkALABK6QAsAFPpACwAVOkALB9NAwAB'
    'AgMEBQYHCAkKCwwNDg8QERITFBUUFBYUFxgZGg==',
  );
}
