// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `mono`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftMonoRecipeSize {
  code('code'),
  meta('meta'),
  tabular('tabular');

  const RaftMonoRecipeSize(this.css);
  final String css;
}

enum RaftMonoRecipeVariant {
  default_('default'),
  primary('primary'),
  information('information'),
  muted('muted'),
  placeholder('placeholder'),
  accent('accent'),
  success('success'),
  warning('warning'),
  danger('danger');

  const RaftMonoRecipeVariant(this.css);
  final String css;
}

class RaftMonoRecipeStyle extends RaftRecipeSlots {
  RaftMonoRecipeStyle({required RaftSlotStyle base})
    : super([base], RaftMonoRecipe.slotNames);
  const RaftMonoRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get base => slotAt(0);
}

abstract final class RaftMonoRecipe {
  static const String recipeName = 'mono';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('size', ['code', 'meta', 'tabular'], 'code', false),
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
  static RaftMonoRecipeStyle resolve({
    RaftMonoRecipeSize? size,
    RaftMonoRecipeVariant? variant,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftMonoRecipeStyle._(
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
    'gQIiAQRiYXNlEa4LAasDARiJBRkFBwUCAwcJBAkFGwYEAAENAwmYBgAHmAYADJgGAAuYBgAK'
    'mAYABpgGAA6YBgAPmAYACIgGARACkCkBEAKQRQEQApBFARACkEUBEAKQPgEQApA+ARACkD4B'
    'EAKQPgMQAggHiEUCBQMJoAcAB6AHAAygBwALoAcACqAHAAagBwAOoAcAD6AHHwgDAAABAgME'
    'BQYHCAkKCwwJDQ4PEBESEhMUFRYXGBka',
  );
}
