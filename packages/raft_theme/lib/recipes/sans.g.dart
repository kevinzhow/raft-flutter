// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `sans`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftSansRecipeSize {
  large('large'),
  body('body'),
  small('small'),
  caption('caption'),
  group('group');

  const RaftSansRecipeSize(this.css);
  final String css;
}

enum RaftSansRecipeVariant {
  default_('default'),
  primary('primary'),
  information('information'),
  muted('muted'),
  placeholder('placeholder'),
  accent('accent'),
  success('success'),
  warning('warning'),
  danger('danger');

  const RaftSansRecipeVariant(this.css);
  final String css;
}

class RaftSansRecipeStyle extends RaftRecipeSlots {
  RaftSansRecipeStyle({required RaftSlotStyle base})
    : super([base], RaftSansRecipe.slotNames);
  const RaftSansRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get base => slotAt(0);
}

abstract final class RaftSansRecipe {
  static const String recipeName = 'sans';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis(
      'size',
      ['large', 'body', 'small', 'caption', 'group'],
      'body',
      false,
    ),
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
  static RaftSansRecipeStyle resolve({
    RaftSansRecipeSize? size,
    RaftSansRecipeVariant? variant,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftSansRecipeStyle._(
    _r.eval([size?.css, variant?.css], states, tokens),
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
    'hgMnAQRiYXNlFqkLBgGqAwEBARaiBQMCBwQBAgMHBAUECQUtBgcCAREGDZgGAAqYBgAQmAYA'
    'D5gGAA6YBgAImAYAE5gGABSYBgALiAYBCQWQPgEJBZA+AQkFkD4BCQWQPgEJBZA+AQkFkD4B'
    'CQWQPgEJBZA+AQkFkD4BEgSQKQESBJBFARIEkEUBEgSQRQESBJA+ARIEkD4BEgSQPgESBJA+'
    'ARIEkD4BFQOQPgEVA5A+ARUDkD4BFQOQPgEVA5A+ARUDkD4BFQOQPgEVA5A+CBUDCwUHAgwA'
    'DpAFAA2QBQAKkAUAEJAFAA+QBQAIkAUAE5AFABSQBQMLAwAAgT4sBAUGBwgJCQoLDA0ODxAR'
    'EhMUFRIWFxgZGhscHR4bHyAhIiMkJSYnKCQpKiss',
  );
}
