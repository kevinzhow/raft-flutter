// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `status`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftStatusRecipeVariant {
  default_('default'),
  primary('primary'),
  information('information'),
  muted('muted'),
  accent('accent'),
  success('success'),
  warning('warning'),
  danger('danger');

  const RaftStatusRecipeVariant(this.css);
  final String css;
}

enum RaftStatusRecipeSize {
  xs('xs'),
  sm('sm'),
  md('md'),
  lg('lg');

  const RaftStatusRecipeSize(this.css);
  final String css;
}

class RaftStatusRecipeStyle extends RaftRecipeSlots {
  RaftStatusRecipeStyle({required RaftSlotStyle root})
    : super([root], RaftStatusRecipe.slotNames);
  const RaftStatusRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
}

abstract final class RaftStatusRecipe {
  static const String recipeName = 'status';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis(
      'variant',
      [
        'default',
        'primary',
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
    RaftRecipeAxis('size', ['xs', 'sm', 'md', 'lg'], 'md', false),
  ];
  static RaftStatusRecipeStyle resolve({
    RaftStatusRecipeVariant? variant,
    RaftStatusRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftStatusRecipeStyle._(
    _r.eval([variant?.css, size?.css], states, tokens),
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
    'ggMJAQRyb290FckEAZgAGqACOwIR+AbLBBcBKgkFAQogCQ0MEAgLBREOCZAJBA8KCwUSsAkA'
    'E7AJABSYJwAEyAAnAASwJwAEsCcABKAnAALIACcAArAnAAKwJwACoCcAA8gAJwADsCcAA7An'
    'AAOgJwAAyAAnAACwJwAAsCcAAKAnAAbIACcABrAnAAawJwAGoCcAB8gAJwAHsCcAB7AnAAeg'
    'JwAByAAnAAGwJwABsCciARQDAAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8=',
  );
}
