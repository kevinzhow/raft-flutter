// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `heading`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftHeadingRecipeLevel {
  v1('1'),
  v2('2'),
  v3('3'),
  v4('4'),
  v5('5'),
  v6('6');

  const RaftHeadingRecipeLevel(this.css);
  final String css;
}

enum RaftHeadingRecipeVariant {
  default_('default'),
  primary('primary'),
  information('information'),
  muted('muted'),
  placeholder('placeholder'),
  accent('accent'),
  success('success'),
  warning('warning'),
  danger('danger');

  const RaftHeadingRecipeVariant(this.css);
  final String css;
}

class RaftHeadingRecipeStyle extends RaftRecipeSlots {
  RaftHeadingRecipeStyle({required RaftSlotStyle base})
    : super([base], RaftHeadingRecipe.slotNames);
  const RaftHeadingRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get base => slotAt(0);
}

abstract final class RaftHeadingRecipe {
  static const String recipeName = 'heading';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('level', ['1', '2', '3', '4', '5', '6'], '1', false),
    RaftRecipeAxis(
      'variant',
      [
        'default',
        'primary',
        'information',
        'muted',
        'placeholder',
        'accent',
        'success',
        'warning',
        'danger',
      ],
      null,
      true,
    ),
  ];
  static RaftHeadingRecipeStyle resolve({
    RaftHeadingRecipeLevel? level,
    RaftHeadingRecipeVariant? variant,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftHeadingRecipeStyle._(
    _r.eval([level?.css, variant?.css], states, tokens),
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
    'rgQsAQRiYXNlGqwLAakDAQEBBAEVkwUBCgECAQUHBQIDBw0JBBABPAcIAAERDRkFiAeABgAR'
    'oAcAD6AHABSgBwAToAcAEqAHAA6gBwAVoAcAFqAHABCQTwIKGQSIB4AGkE+AB5BPgAeQT4AH'
    'kE+AB5BPgAeQT4AHkE+AB5BPgAeYTwIMGQOIB4AGkE+AB5BPgAeQT4AHkE+AB5BPgAeQT4AH'
    'kE+AB5BPgAeYTwILGAKIB4AGkE+AB5BPgAeQT4AHkE+AB5BPgAeQT4AHkE+AB5BPgAcBEAaI'
    'TwEJB4gGAgkHEZgGAA+YBgAUmAYAE5gGABKYBgAOmAYAFZgGABaYBphFARcGiAYBFwaQRQEX'
    'BpBFARcGkEUBFwaQRQEXBpBFARcGkEUBFwaQRQEXBpBFPxcGEAMAAQIDBAUGBwgJCgsMDQ4P'
    'EBESExQVFhcYGRobHB0eHyAhIiMkJSYnKCkqKywtLi8wMTIzNDU2Nzg5Ojs=',
  );
}
