// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `avatar`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftAvatarRecipeType {
  agent('agent'),
  human('human'),
  server('server');

  const RaftAvatarRecipeType(this.css);
  final String css;
}

enum RaftAvatarRecipeSize {
  xl('xl'),
  lg('lg'),
  md('md'),
  sm('sm'),
  xs('xs'),
  v2xs('2xs'),
  v3xs('3xs');

  const RaftAvatarRecipeSize(this.css);
  final String css;
}

class RaftAvatarRecipeStyle extends RaftRecipeSlots {
  RaftAvatarRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle image,
    required RaftSlotStyle fallback,
    required RaftSlotStyle badge,
    required RaftSlotStyle dot,
    required RaftSlotStyle group,
    required RaftSlotStyle groupButton,
  }) : super([
         root,
         image,
         fallback,
         badge,
         dot,
         group,
         groupButton,
       ], RaftAvatarRecipe.slotNames);
  const RaftAvatarRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get image => slotAt(1);
  RaftSlotStyle get fallback => slotAt(2);
  RaftSlotStyle get badge => slotAt(3);
  RaftSlotStyle get dot => slotAt(4);
  RaftSlotStyle get group => slotAt(5);
  RaftSlotStyle get groupButton => slotAt(6);
}

abstract final class RaftAvatarRecipe {
  static const String recipeName = 'avatar';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('type', ['agent', 'human', 'server'], null, true),
    RaftRecipeAxis(
      'size',
      ['xl', 'lg', 'md', 'sm', 'xs', '2xs', '3xs'],
      null,
      true,
    ),
  ];
  static RaftAvatarRecipeStyle resolve({
    RaftAvatarRecipeType? type_,
    RaftAvatarRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftAvatarRecipeStyle._(
    _r.eval([type_?.css, size?.css], states, tokens),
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
    '3AUcBwRyb290BWltYWdlCGZhbGxiYWNrBWJhZGdlA2SAGAVncm91cAuQBQ9CdXR0b25qpwEQ'
    'mwEOiQIByAAAFBsjvQEYEAQJBwERJ+MCGwUQJwoHO8kAIAEBAYAvgAIAA7gQHi0B+wERBReT'
    'AQkYBJQBFAIBAgMJrAEYBAoMCgEFEQiQKX8HAiMuIBZIIgxDVB9bRkdYVxkaZloDY01VGx9j'
    'RkcDCAoPUlUiZUghZ2YRDgkMEAUHDQsEBh0SaVhdAQBVTlFPPTk4MTAvNDc2NUI/PickIywp'
    'KBhFRkdOAjs6Li0zMkEmK1UZGhNmTzxAJSoERB9GZBNURVsbRlNWGBdJSkxLaAUeHVAgHA3I'
    'AHwBYlnJAA0BWmHKAA0AYMoADQBfygANAF7KAA0AXMoADQEUDsgADQIUYlnJAA4CWhRhywAO'
    'AGDLAA4AX8sADgBeywAOywBnABXJABwAFcwAZwAVywBnABXLAGcAFcsAZwAVywBnABXLAGcA'
    'FskAHAAWzABnABbLAGcAFssAZwAWywBnABbLAGcuFlwDAAcICQoLCwwNDg8QERISExQVFhcY'
    'GRkaGxwdHh8gICEAAQACAAMABAAFAAY=',
  );
}
